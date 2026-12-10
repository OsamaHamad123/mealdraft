import type { TokensUsed } from "../guards/quota.ts";
import type { MealAnswer } from "./meal_answer.ts";

/** The only thing the rest of the server knows about the AI. */
export interface AiProvider {
  readMeal(
    jpeg: Uint8Array,
    signal: AbortSignal,
  ): Promise<{ answer: MealAnswer; tokens: TokensUsed }>;

  /** Pieces of the answer as they are written, then one `tokens` at the end. */
  chat(question: ChatQuestion, signal: AbortSignal): AsyncIterable<ChatPiece>;
}

export type ChatTurn = { role: "user" | "assistant"; text: string };

export type ChatQuestion = {
  question: string;
  /** The messages before it, oldest first. */
  history: ChatTurn[];
  /** The user's meals and totals, written by the app. */
  journal: string;
};

export type ChatPiece = { text: string } | { tokens: TokensUsed };

/** The AI was asked but gave nothing usable. It may still have cost tokens. */
export class AiFailure extends Error {
  constructor(
    message: string,
    readonly tokens: TokensUsed = { input: 0, output: 0 },
  ) {
    super(message);
  }
}
