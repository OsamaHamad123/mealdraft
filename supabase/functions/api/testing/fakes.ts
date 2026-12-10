import { delay } from "@std/async/delay";
import type { MealAnswer } from "../ai/meal_answer.ts";
import type { AiProvider, ChatPiece, ChatQuestion } from "../ai/provider.ts";

/** Only the header of a JPEG. Enough, because the server never decodes it. */
export function tinyJpeg(width = 800, height = 600): Uint8Array<ArrayBuffer> {
  const bytes = new Uint8Array([
    ...[0xff, 0xd8],
    ...[0xff, 0xe0, 0x00, 0x04, 0x4a, 0x46],
    ...[0xff, 0xc0, 0x00, 0x0b, 8, 0, 0, 0, 0, 1, 1, 0x11, 0],
    ...[0xff, 0xd9],
  ]);
  const view = new DataView(bytes.buffer);
  view.setUint16(13, height);
  view.setUint16(15, width);
  return bytes;
}

export const toast: MealAnswer = {
  result: "meal",
  meal: {
    name: "Cheese toast",
    items: [
      {
        name: "Toast",
        portion: "1 slice",
        kcalLow: 80,
        kcalHigh: 120,
        doubt: null,
      },
      {
        name: "Melted cheese",
        portion: "about 30 g",
        kcalLow: 90,
        kcalHigh: 150,
        doubt: "The cheese may hide butter.",
      },
    ],
  },
};

export class FakeAi implements AiProvider {
  calls = 0;
  tokens = { input: 1200, output: 300 };

  constructor(public answer: MealAnswer | Error = toast) {}

  readMeal() {
    this.calls++;
    return this.answer instanceof Error
      ? Promise.reject(this.answer)
      : Promise.resolve({ answer: this.answer, tokens: this.tokens });
  }

  asked: ChatQuestion[] = [];
  signal?: AbortSignal;

  /** An Error in the list breaks the answer at that point. */
  pieces: (string | Error)[] = ["The lentil ", "soup, at 180–260 kcal."];
  pauseMs = 0;

  async *chat(
    question: ChatQuestion,
    signal: AbortSignal,
  ): AsyncGenerator<ChatPiece> {
    this.calls++;
    this.asked.push(question);
    this.signal = signal;
    for (const piece of this.pieces) {
      await delay(this.pauseMs, { signal });
      if (piece instanceof Error) throw piece;
      yield { text: piece };
    }
    yield { tokens: this.tokens };
  }
}
