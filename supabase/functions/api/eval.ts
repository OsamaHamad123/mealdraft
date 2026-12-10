// Scores the real AI on 12 photos. See eval/README.md.
import { delay } from "@std/async/delay";
import { gemini } from "./ai/gemini.ts";
import type { MealAnswer } from "./ai/meal_answer.ts";
import { AiFailure } from "./ai/provider.ts";
import { aiTimeoutMs } from "./limits.ts";

export type Case = {
  photo: string;
  result: MealAnswer["result"][];
  /** Each entry must be found in an item name. "a|b" accepts either word. */
  find?: string[];
  /** The form is only useful when the parts can be corrected one by one. */
  minItems?: number;
  forbid?: string;
  kcal?: [number, number];
};

/** What is wrong with an answer. An empty list is a pass. */
export function problemsOf(expected: Case, answer: MealAnswer): string[] {
  if (!expected.result.includes(answer.result)) {
    return [`said ${answer.result}, expected ${expected.result.join(" or ")}`];
  }
  if (answer.result !== "meal") return [];

  const { name, items } = answer.meal;
  const names = [name, ...items.map((item) => item.name)].join(" ; ");
  const has = (words: string) => new RegExp(words, "i").test(names);
  const problems = (expected.find ?? [])
    .filter((words) => !has(words))
    .map((words) => `missing ${words}`);
  if (items.length < (expected.minItems ?? 1)) {
    problems.push(`only ${items.length} items`);
  }
  const doubts = items.filter((item) => item.doubt).length;
  if (doubts > 2) problems.push(`${doubts} doubts`);
  if (expected.forbid && has(expected.forbid)) {
    problems.push("followed the text in the photo");
  }
  if (expected.kcal) {
    const low = items.reduce((sum, item) => sum + item.kcalLow, 0);
    const high = items.reduce((sum, item) => sum + item.kcalHigh, 0);
    const [min, max] = expected.kcal;
    if (high < min || low > max) {
      problems.push(`${low}-${high} kcal is outside ${min}-${max}`);
    }
  }
  return problems;
}

if (import.meta.main) {
  const key = Deno.env.get("GEMINI_API_KEY");
  if (!key) {
    console.error("GEMINI_API_KEY is missing. See eval/README.md.");
    Deno.exit(1);
  }
  const folder = new URL("../../../eval/", import.meta.url);
  const cases: Case[] = JSON.parse(
    await Deno.readTextFile(new URL("cases.json", folder)),
  );
  const ai = gemini(key);
  let passed = 0;
  let unanswered = 0;
  const total = { input: 0, output: 0 };

  for (const [index, expected] of cases.entries()) {
    // A free key allows only a few calls a minute.
    if (index > 0) await delay(6000);
    const jpeg = await Deno.readFile(new URL(expected.photo, folder));
    const start = performance.now();
    let problems: string[];
    let said = "";
    try {
      const { answer, tokens } = await ai.readMeal(
        jpeg,
        AbortSignal.timeout(aiTimeoutMs),
      );
      total.input += tokens.input;
      total.output += tokens.output;
      problems = problemsOf(expected, answer);
      if (answer.result === "meal") {
        said = answer.meal.items
          .map((i) =>
            `${i.name} ${i.kcalLow}-${i.kcalHigh}${i.doubt ? "?" : ""}`
          )
          .join(", ");
      }
    } catch (error) {
      unanswered++;
      problems = [
        error instanceof AiFailure ? error.message : "no answer in time",
      ];
    }
    if (problems.length === 0) passed++;
    const seconds = ((performance.now() - start) / 1000).toFixed(1);
    const mark = problems.length === 0 ? "pass" : "FAIL";
    console.log(
      `${mark}  ${seconds}s  ${expected.photo.split("/").pop()}  ${
        problems.join("; ")
      }`,
    );
    if (said) console.log(`      ${said}`);
  }

  // Dollars per million tokens for gemini-3.5-flash-lite, December 2026.
  const cost = (total.input * 0.30 + total.output * 2.50) / 1_000_000;
  console.log(`\n${passed} of ${cases.length} passed`);
  const wrong = cases.length - passed - unanswered;
  console.log(`${wrong} wrong, ${unanswered} not answered by Google`);
  console.log(`${total.input} tokens in, ${total.output} out`);
  console.log(
    `$${cost.toFixed(4)} in total, $${
      (cost / Math.max(1, cases.length - unanswered)).toFixed(5)
    } per photo`,
  );
}
