import { encodeBase64 } from "@std/encoding/base64";
import { delay } from "@std/async/delay";
import type { TokensUsed } from "../guards/quota.ts";
import { mealSchema, parseMealAnswer } from "./meal_answer.ts";
import { mealPrompt } from "./meal_prompt.ts";
import { AiFailure, type AiProvider } from "./provider.ts";

const endpoint =
  "https://generativelanguage.googleapis.com/v1beta/interactions";

/** The only file that knows Google's format. */
export function gemini(
  apiKey: string,
  model = "gemini-3.5-flash-lite",
  send: typeof fetch = fetch,
  retryDelayMs = 1000,
): AiProvider {
  return {
    async readMeal(jpeg, signal) {
      const { text, tokens } = await ask({
        model,
        system_instruction: mealPrompt,
        input: [
          { type: "text", text: "Write the draft for this photo." },
          { type: "image", mime_type: "image/jpeg", data: encodeBase64(jpeg) },
        ],
        response_format: {
          type: "text",
          mime_type: "application/json",
          schema: mealSchema,
        },
        generation_config: {
          max_output_tokens: 1500,
          thinking_level: "minimal",
        },
        // Google keeps requests by default. We ask it not to.
        store: false,
      }, signal);
      const answer = parseMealAnswer(text);
      if (!answer) {
        throw new AiFailure("answer does not fit the schema", tokens);
      }
      return { answer, tokens };
    },
  };

  async function ask(
    body: unknown,
    signal: AbortSignal,
  ): Promise<{ text: string; tokens: TokensUsed }> {
    const post = () =>
      send(endpoint, {
        method: "POST",
        headers: {
          "x-goog-api-key": apiKey,
          "content-type": "application/json",
        },
        body: JSON.stringify(body),
        signal,
      });
    let response = await post();
    if (response.status === 503) {
      // Google was too busy and did no work, so asking once more is not paid
      // twice. Every other problem is left to the user.
      await response.body?.cancel();
      await delay(retryDelayMs, { signal });
      response = await post();
    }
    if (!response.ok) {
      // The body may repeat our request, so only its short code is kept.
      const code = await response.json()
        .then((json) => String(json?.error?.code).slice(0, 40))
        .catch(() => "unreadable");
      throw new AiFailure(`HTTP ${response.status} ${code}`);
    }

    const reply = await response.json() as GeminiReply;
    const tokens = {
      input: reply.usage?.total_input_tokens ?? 0,
      output: (reply.usage?.total_output_tokens ?? 0) +
        (reply.usage?.total_thought_tokens ?? 0),
    };
    if (reply.status !== "completed") {
      throw new AiFailure(`status ${reply.status}`, tokens);
    }
    const text = (reply.steps ?? [])
      .filter((step) => step.type === "model_output")
      .flatMap((step) => step.content ?? [])
      .map((part) => part.type === "text" ? part.text ?? "" : "")
      .join("");
    return { text, tokens };
  }
}

type GeminiReply = {
  status?: string;
  steps?: {
    type?: string;
    content?: { type?: string; text?: string }[];
  }[];
  usage?: {
    total_input_tokens?: number;
    total_output_tokens?: number;
    total_thought_tokens?: number;
  };
};
