import { assertEquals, assertRejects } from "@std/assert";
import { gemini } from "../ai/gemini.ts";
import { parseMealAnswer } from "../ai/meal_answer.ts";
import { AiFailure } from "../ai/provider.ts";
import { tinyJpeg } from "../testing/fakes.ts";

const item = {
  name: "Rice",
  portion: "1 cup",
  kcal_low: 200,
  kcal_high: 260,
  doubt: null,
};
const reply = (text: string, status = "completed") => ({
  status,
  steps: [
    { type: "thought", content: [{ type: "text", text: "not for the user" }] },
    { type: "model_output", content: [{ type: "text", text }] },
  ],
  usage: {
    total_input_tokens: 1300,
    total_output_tokens: 200,
    total_thought_tokens: 40,
  },
});

function fakeGoogle(body: unknown, status = 200) {
  const sent: { url: string; init: RequestInit }[] = [];
  const send = ((url: string, init: RequestInit) => {
    sent.push({ url, init });
    return Promise.resolve(Response.json(body, { status }));
  }) as typeof fetch;
  const read = () =>
    gemini("the-key", "the-model", send).readMeal(
      tinyJpeg(),
      AbortSignal.timeout(1000),
    );
  return { sent, read };
}

Deno.test("reads the answer and counts thinking as paid output", async () => {
  const { read } = fakeGoogle(
    reply(JSON.stringify({ result: "meal", name: "Rice", items: [item] })),
  );
  const { answer, tokens } = await read();
  assertEquals(answer.result, "meal");
  assertEquals(tokens, { input: 1300, output: 240 });
});

Deno.test("asks Google to store nothing and caps the output", async () => {
  const { read, sent } = fakeGoogle(
    reply('{"result":"not_food","name":"","items":[]}'),
  );
  await read();
  const body = JSON.parse(sent[0]!.init.body as string);
  assertEquals(body.store, false);
  assertEquals(body.generation_config.max_output_tokens, 1500);
  // The key travels in a header. In a URL it could end up in logs.
  assertEquals(sent[0]!.url.includes("the-key"), false);
});

Deno.test("a busy Google is asked once more, and only once", async () => {
  const good = reply('{"result":"not_food","name":"","items":[]}');
  for (const busyTimes of [1, 2]) {
    let calls = 0;
    const send = (() => {
      calls++;
      return Promise.resolve(
        calls <= busyTimes
          ? Response.json({ error: { code: "service_unavailable" } }, {
            status: 503,
          })
          : Response.json(good),
      );
    }) as typeof fetch;
    const answer = gemini("k", "m", send, 0).readMeal(
      tinyJpeg(),
      AbortSignal.timeout(1000),
    );
    if (busyTimes === 1) {
      assertEquals((await answer).answer, { result: "not_food" });
    } else {
      await assertRejects(() => answer, AiFailure, "HTTP 503");
    }
    assertEquals(calls, 2);
  }
});

Deno.test("every bad reply becomes an AiFailure", async (t) => {
  const cases: [string, unknown, number, string][] = [
    [
      "no credit left",
      { error: { code: "payment_required", message: "Depleted" } },
      402,
      "HTTP 402 payment_required",
    ],
    ["cut by the token limit", reply("{", "incomplete"), 200, "incomplete"],
    ["blocked", { status: "failed", errors: [{}] }, 200, "failed"],
    ["not JSON", reply("Sure! Here it is"), 200, "schema"],
    ["no text at all", { status: "completed", steps: [] }, 200, "schema"],
  ];
  for (const [name, body, status, message] of cases) {
    await t.step(name, async () => {
      await assertRejects(fakeGoogle(body, status).read, AiFailure, message);
    });
  }
});

Deno.test("an answer is cleaned before anyone sees it", async (t) => {
  const parse = (items: unknown[], name = "Lunch") =>
    parseMealAnswer(JSON.stringify({ result: "meal", name, items }));
  const only = (change: object) => {
    const answer = parse([{ ...item, ...change }]);
    return answer?.result === "meal" ? answer.meal.items[0] : answer;
  };

  await t.step("swapped numbers are put in order", () => {
    assertEquals(only({ kcal_low: 300, kcal_high: 100 }), {
      name: "Rice",
      portion: "1 cup",
      kcalLow: 100,
      kcalHigh: 300,
      doubt: null,
    });
  });
  await t.step("silly numbers are clamped", () => {
    const { kcalLow, kcalHigh } = only({
      kcal_low: -5,
      kcal_high: 99999,
    }) as { kcalLow: number; kcalHigh: number };
    assertEquals([kcalLow, kcalHigh], [0, 3000]);
  });
  await t.step("long and multi-line text is cut to one line", () => {
    const { name } = only({ name: "Rice\n\u0000" + "x".repeat(500) }) as {
      name: string;
    };
    assertEquals(name.length, 60);
    assertEquals(name.startsWith("Rice x"), true);
  });
  await t.step("a broken item is dropped, the others stay", () => {
    const answer = parse([{ name: "Mystery" }, item, null]);
    assertEquals(answer?.result === "meal" && answer.meal.items.length, 1);
  });
  await t.step("never more than eight items", () => {
    const answer = parse(Array(30).fill(item));
    assertEquals(answer?.result === "meal" && answer.meal.items.length, 8);
  });
  await t.step("a meal with no items is unclear", () => {
    assertEquals(parse([]), { result: "unclear" });
  });
  await t.step("a nameless meal takes the name of its first item", () => {
    const answer = parse([item], " ");
    assertEquals(answer?.result === "meal" && answer.meal.name, "Rice");
  });
});
