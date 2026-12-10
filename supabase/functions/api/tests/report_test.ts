import { assertEquals } from "@std/assert";
import { createApp } from "../app.ts";
import { Quota } from "../guards/quota.ts";
import { dailyLimits, maxAnswerChars } from "../limits.ts";
import { openDatabase, sqlAs } from "../testing/database.ts";

const example = JSON.parse(
  await Deno.readTextFile(
    new URL("../../../../contracts/report_request.json", import.meta.url),
  ),
);

async function setUp() {
  const db = await openDatabase();
  const app = createApp({
    quota: new Quota(sqlAs(db)),
    ai: null,
    publishableKeys: ["public-key"],
    allowedOrigins: [],
    hashSecret: "secret",
    log: () => {},
  });
  const report = (body: unknown = example) =>
    app.request("/api/v1/report", {
      method: "POST",
      body: JSON.stringify(body),
      headers: {
        apikey: "public-key",
        "x-install-id": "00000000-0000-4000-8000-000000000001",
        "cf-connecting-ip": "10.0.0.1",
      },
    });
  const rows = async () =>
    (await db.query("select kind, reason, answer from answer_reports")).rows;
  return { db, report, rows };
}

Deno.test("a report is kept without any trace of the sender", async () => {
  const { db, report, rows } = await setUp();
  // Also while the AI is off: the answer may be from yesterday.
  await db.exec("update app_settings set ai_enabled = false");
  const response = await report();
  assertEquals(response.status, 204);
  assertEquals(await rows(), [example]);
  const columns = await db.query(
    "select * from answer_reports",
  );
  assertEquals(columns.fields.map((field) => field.name), [
    "id",
    "created_at",
    "kind",
    "reason",
    "answer",
  ]);
});

Deno.test("reports have their own daily limit", async () => {
  const { report, rows } = await setUp();
  for (let i = 0; i < dailyLimits.report.device; i++) {
    assertEquals((await report()).status, 204);
  }
  assertEquals((await report()).status, 429);
  assertEquals((await rows()).length, dailyLimits.report.device);
});

Deno.test("wrong reports are refused", async () => {
  const { report, rows } = await setUp();
  for (
    const body of [
      null,
      [],
      { ...example, kind: "video" },
      { ...example, reason: "because" },
      { ...example, answer: " " },
      { ...example, answer: "a".repeat(maxAnswerChars + 1) },
    ]
  ) {
    assertEquals((await report(body)).status, 400);
  }
  // The longest answer in the widest letters still fits.
  const wide = { ...example, answer: "ﷺ".repeat(maxAnswerChars) };
  assertEquals((await report(wide)).status, 204);
  assertEquals((await rows()).length, 1);
});

Deno.test("reports are deleted after 90 days", async () => {
  const { db, report, rows } = await setUp();
  await db.exec(`
    insert into answer_reports (created_at, kind, reason, answer) values
      (now() - interval '91 days', 'chat', 'wrong', 'old'),
      (now() - interval '89 days', 'chat', 'wrong', 'newer')
  `);
  await report();
  assertEquals(
    (await rows() as { answer: string }[]).map((row) => row.answer),
    ["newer", example.answer],
  );
});
