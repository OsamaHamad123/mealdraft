import { encodeBase64 } from "@std/encoding/base64";
import { delay } from "@std/async/delay";
import type { TokensUsed } from "../guards/quota.ts";
import { chatPrompt } from "./chat_prompt.ts";
import { mealSchema, parseMealAnswer } from "./meal_answer.ts";
import { mealPrompt } from "./meal_prompt.ts";
import { AiFailure, type AiProvider } from "./provider.ts";
import { readEventData } from "./sse.ts";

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

    async *chat({ question, history, journal }, signal) {
      const response = await post({
        model,
        stream: true,
        // The log goes first, so the question is the last thing it reads.
        // Without < and > the log can't close its own tag.
        system_instruction: `${chatPrompt}\n\n<journal>\n${
          journal.replace(/[<>]/g, " ")
        }\n</journal>`,
        input: [...history, { role: "user", text: question }].map((turn) => ({
          type: turn.role === "user" ? "user_input" : "model_output",
          content: [{ type: "text", text: turn.text }],
        })),
        generation_config: {
          max_output_tokens: 500,
          thinking_level: "minimal",
        },
        store: false,
      }, signal);

      for await (const data of readEventData(response.body!)) {
        if (data === "[DONE]") break;
        const event = JSON.parse(data) as GeminiEvent;
        switch (event.event_type) {
          case "step.delta":
            if (event.delta?.type === "text" && event.delta.text) {
              yield { text: event.delta.text };
            }
            break;
          case "interaction.completed":
            yield { tokens: tokensOf(event.interaction) };
            return;
          case "error":
            throw new AiFailure(
              `stream ${String(event.error?.code).slice(0, 40)}`,
            );
        }
      }
      throw new AiFailure("stream ended early");
    },
  };

  async function post(body: unknown, signal: AbortSignal): Promise<Response> {
    const once = () =>
      send(endpoint, {
        method: "POST",
        headers: {
          "x-goog-api-key": apiKey,
          "content-type": "application/json",
        },
        body: JSON.stringify(body),
        signal,
      });
    let response = await once();
    if (response.status === 503) {
      // Google was too busy and did no work, so asking once more is not paid
      // twice. Every other problem is left to the user.
      await response.body?.cancel();
      await delay(retryDelayMs, { signal });
      response = await once();
    }
    if (!response.ok) {
      // The body may repeat our request, so only its short code is kept.
      const code = await response.json()
        .then((json) => String(json?.error?.code).slice(0, 40))
        .catch(() => "unreadable");
      throw new AiFailure(`HTTP ${response.status} ${code}`);
    }
    return response;
  }

  async function ask(
    body: unknown,
    signal: AbortSignal,
  ): Promise<{ text: string; tokens: TokensUsed }> {
    const reply = await (await post(body, signal)).json() as GeminiReply;
    const tokens = tokensOf(reply);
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

function tokensOf(reply?: GeminiReply): TokensUsed {
  return {
    input: reply?.usage?.total_input_tokens ?? 0,
    // Thinking is paid like an answer.
    output: (reply?.usage?.total_output_tokens ?? 0) +
      (reply?.usage?.total_thought_tokens ?? 0),
  };
}

type GeminiEvent = {
  event_type?: string;
  delta?: { type?: string; text?: string };
  interaction?: GeminiReply;
  error?: { code?: string };
};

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
