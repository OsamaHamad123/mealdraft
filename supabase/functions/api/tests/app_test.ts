import { assert, assertEquals, assertStringIncludes } from "@std/assert";
import { AiFailure } from "../ai/provider.ts";
import { createApp } from "../app.ts";
import { Quota } from "../guards/quota.ts";
import { dailyLimits, maxPhotoBytes } from "../limits.ts";
import { openDatabase, sqlAs } from "../testing/database.ts";
import { FakeAi, tinyJpeg } from "../testing/fakes.ts";

const site = "https://mealdraft.example";
const now = new Date("2026-12-10T21:30:00Z");

const contract = async (name: string) =>
  JSON.parse(
    await Deno.readTextFile(
      new URL(`../../../../contracts/${name}.json`, import.meta.url),
    ),
  );

async function setUp() {
  const db = await openDatabase();
  const ai = new FakeAi();
  const logs: string[] = [];
  const deps = {
    quota: new Quota(sqlAs(db)),
    ai,
    publishableKeys: ["public-key"],
    allowedOrigins: [site],
    hashSecret: "secret",
    now: () => now,
    log: (line: string) => logs.push(line),
  };
  const app = createApp(deps);

  const send = (
    path: string,
    { body, device = 1, ip = "10.0.0.1", headers = {} }: {
      body?: BodyInit;
      device?: number;
      ip?: string;
      headers?: Record<string, string>;
    } = {},
  ) =>
    app.request(`/api/v1/${path}`, {
      method: body ? "POST" : "GET",
      body,
      headers: {
        apikey: "public-key",
        "x-install-id": `00000000-0000-4000-8000-${
          String(device).padStart(12, "0")
        }`,
        "cf-connecting-ip": ip,
        ...headers,
      },
    });
  const analyze = (options: Parameters<typeof send>[1] = {}) =>
    send("analyze", { body: tinyJpeg(), ...options });
  return { db, ai, deps, logs, app, send, analyze };
}

Deno.test("each answer matches the shared contract", async (t) => {
  for (const result of ["meal", "not_food", "unclear"] as const) {
    await t.step(result, async () => {
      const { ai, analyze } = await setUp();
      if (result !== "meal") ai.answer = { result };
      const response = await analyze();
      assertEquals(response.status, 200);
      assertEquals(await response.json(), await contract(`analyze_${result}`));
    });
  }
});

Deno.test("status shows what is left", async () => {
  const { send, analyze } = await setUp();
  assertEquals(await (await send("status")).json(), await contract("status"));
  await analyze();
  assertEquals((await (await send("status")).json()).photosLeft, 4);
});

Deno.test("a device stops at its daily limit", async () => {
  const { ai, analyze } = await setUp();
  for (let i = 0; i < dailyLimits.photo.device; i++) {
    assertEquals((await analyze()).status, 200);
  }
  const refused = await analyze();
  assertEquals(refused.status, 429);
  assertEquals(await refused.json(), await contract("error_limit_reached"));
  assertEquals(ai.calls, dailyLimits.photo.device);
});

Deno.test("new devices behind one address share the address limit", async () => {
  const { ai, analyze } = await setUp();
  const responses = await Promise.all(
    Array.from({ length: 20 }, (_, i) => analyze({ device: i })),
  );
  assertEquals(responses.filter((r) => r.status === 200).length, 15);
  assertEquals(ai.calls, 15);
  const refused = responses.find((r) => r.status === 429)!;
  assertEquals((await refused.json()).scope, "ip");
});

Deno.test("the whole app stops at its daily limit", async () => {
  const { ai, analyze } = await setUp();
  const responses = await Promise.all(
    Array.from(
      { length: 70 },
      (_, i) => analyze({ device: i, ip: `10.0.0.${i}` }),
    ),
  );
  assertEquals(responses.filter((r) => r.status === 200).length, 60);
  assertEquals(ai.calls, 60);
  const refused = responses.find((r) => r.status === 429)!;
  assertEquals((await refused.json()).scope, "app");
});

Deno.test("an AI failure gives the device its use back, not the app", async () => {
  const { ai, db, logs, analyze, send } = await setUp();
  ai.answer = new AiFailure("HTTP 402 payment_required", {
    input: 10,
    output: 2,
  });
  const response = await analyze();
  assertEquals(response.status, 503);
  assertEquals(await response.json(), await contract("error_ai_unavailable"));
  assertEquals((await (await send("status")).json()).photosLeft, 5);

  const app = await db.query(
    "select used from quota_counters where scope = 'app'",
  );
  assertEquals(app.rows, [{ used: 1 }]);
  const usage = await db.query(
    "select calls, errors, tokens_in, tokens_out from usage_daily",
  );
  assertEquals(usage.rows, [
    { calls: 1, errors: 1, tokens_in: 10, tokens_out: 2 },
  ]);
  assertEquals(logs, ["analyze failed: HTTP 402 payment_required"]);
});

Deno.test("no AI call when the counter can't be read", async () => {
  const { ai, deps } = await setUp();
  const app = createApp({
    ...deps,
    quota: new Quota(() => Promise.reject(new Error("database is down"))),
  });
  const response = await app.request("/api/v1/analyze", {
    method: "POST",
    body: tinyJpeg(),
    headers: { apikey: "public-key", "x-install-id": crypto.randomUUID() },
  });
  assertEquals(response.status, 503);
  assertEquals(ai.calls, 0);
});

Deno.test("the switch in the database turns the AI off", async () => {
  const { ai, db, analyze, send } = await setUp();
  await db.exec("update app_settings set ai_enabled = false");
  assertEquals((await analyze()).status, 503);
  assertEquals((await (await send("status")).json()).ai, false);
  assertEquals(ai.calls, 0);
});

Deno.test("without an AI key nothing is counted", async () => {
  const { deps, send } = await setUp();
  const app = createApp({ ...deps, ai: null });
  const response = await app.request("/api/v1/analyze", {
    method: "POST",
    body: tinyJpeg(),
    headers: { apikey: "public-key", "x-install-id": crypto.randomUUID() },
  });
  assertEquals(response.status, 503);
  assertEquals((await (await send("status")).json()).photosLeft, 5);
});

Deno.test("bad photos are refused before anything is counted", async (t) => {
  const { ai, analyze, send } = await setUp();
  const tooBig = new Uint8Array(maxPhotoBytes + 1);
  tooBig.set(tinyJpeg());
  const endless = () =>
    new ReadableStream({
      pull: (stream) => stream.enqueue(new Uint8Array(64 * 1024)),
    });
  const cases: Record<string, BodyInit> = {
    "not a photo": "hello",
    "a PNG": new Uint8Array([0x89, 0x50, 0x4e, 0x47, 13, 10, 26, 10, 0, 0, 0]),
    "a cut JPEG": tinyJpeg().slice(0, 10),
    "too many pixels": tinyJpeg(4000, 3000),
    "too many bytes": tooBig,
    "an endless upload without a length": endless(),
  };
  for (const [name, body] of Object.entries(cases)) {
    await t.step(name, async () => {
      const response = await analyze({ body });
      assertEquals(response.status, 422);
      assertEquals(
        await response.json(),
        await contract("error_photo_rejected"),
      );
    });
  }
  assertEquals(ai.calls, 0);
  assertEquals((await (await send("status")).json()).photosLeft, 5);
});

Deno.test("callers that are not our app are refused", async (t) => {
  const { ai, analyze } = await setUp();
  const cases: [string, Record<string, string>, number][] = [
    ["no key", { apikey: "" }, 403],
    ["a wrong key", { apikey: "other" }, 403],
    ["another website", { origin: "https://evil.example" }, 403],
    ["a broken install id", { "x-install-id": "1' or 1=1" }, 400],
  ];
  for (const [name, headers, status] of cases) {
    await t.step(name, async () => {
      assertEquals((await analyze({ headers })).status, status);
    });
  }
  assertEquals(ai.calls, 0);
});

Deno.test("our website may call from the browser, others may not", async () => {
  const { app } = await setUp();
  const preflight = (origin: string) =>
    app.request("/api/v1/analyze", {
      method: "OPTIONS",
      headers: { origin, "access-control-request-method": "POST" },
    });
  const ours = await preflight(site);
  assertEquals(ours.headers.get("access-control-allow-origin"), site);
  assertStringIncludes(
    ours.headers.get("access-control-allow-headers")!,
    "x-install-id",
  );
  const other = await preflight("https://evil.example");
  assertEquals(other.headers.get("access-control-allow-origin"), null);
});

Deno.test("errors reach the browser with permission to read them", async () => {
  const { analyze } = await setUp();
  const response = await analyze({ body: "bad", headers: { origin: site } });
  assertEquals(response.status, 422);
  assertEquals(response.headers.get("access-control-allow-origin"), site);
});

Deno.test("the database never sees the device or the address", async () => {
  const { db, analyze } = await setUp();
  await analyze({ ip: "203.0.113.7" });
  const rows = JSON.stringify(
    (await db.query("select * from quota_counters")).rows,
  );
  assert(!rows.includes("203.0.113.7"));
  assert(!rows.includes("00000000-0000-4000"));
});
