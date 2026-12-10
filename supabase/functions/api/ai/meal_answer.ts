/** What the app receives. Field names are ours, not the AI provider's. */
export type MealItem = {
  name: string;
  portion: string;
  kcalLow: number;
  kcalHigh: number;
  doubt: string | null;
};

export type MealAnswer =
  | { result: "meal"; meal: { name: string; items: MealItem[] } }
  | { result: "not_food" }
  | { result: "unclear" };

export const maxItems = 8;
export const maxKcalPerItem = 3000;

/** The shape that the AI must fill. Descriptions guide it. */
export const mealSchema = {
  type: "object",
  properties: {
    result: {
      type: "string",
      enum: ["meal", "not_food", "unclear"],
      description:
        "meal: food or drink is visible. not_food: the photo clearly shows something else. unclear: too dark, blurred or far away to tell.",
    },
    name: {
      type: "string",
      description:
        "Short everyday name of the whole meal. Empty unless result is meal.",
    },
    items: {
      type: "array",
      maxItems,
      description: "Each separate food or drink. Empty unless result is meal.",
      items: {
        type: "object",
        properties: {
          name: { type: "string", description: "Everyday name, 1 to 5 words." },
          portion: {
            type: "string",
            description:
              "Visible amount in simple words, such as '1 slice' or 'about 1 cup'.",
          },
          kcal_low: {
            type: "integer",
            minimum: 0,
            maximum: maxKcalPerItem,
            description: "Lowest realistic calories for this portion.",
          },
          kcal_high: {
            type: "integer",
            minimum: 0,
            maximum: maxKcalPerItem,
            description: "Highest realistic calories for this portion.",
          },
          doubt: {
            type: ["string", "null"],
            description:
              "If the user should check this item, one short sentence saying why. Otherwise null.",
          },
        },
        required: ["name", "portion", "kcal_low", "kcal_high", "doubt"],
        additionalProperties: false,
      },
    },
  },
  required: ["result", "name", "items"],
  additionalProperties: false,
} as const;

/**
 * Turns the AI's text into an answer we can trust, or null if it is broken.
 * The schema already asks for all this, but a schema is a request and this is
 * the check: the app must never receive a surprise.
 */
export function parseMealAnswer(text: string): MealAnswer | null {
  let raw: unknown;
  try {
    raw = JSON.parse(text);
  } catch {
    return null;
  }
  if (!isRecord(raw)) return null;
  if (raw.result === "not_food" || raw.result === "unclear") {
    return { result: raw.result };
  }
  if (raw.result !== "meal" || !Array.isArray(raw.items)) return null;

  const items = raw.items.map(parseItem).filter((item) => item !== null)
    .slice(0, maxItems);
  // "It is a meal, but I can name nothing in it" helps nobody.
  if (items.length === 0) return { result: "unclear" };
  return {
    result: "meal",
    meal: { name: clean(raw.name, 80) || items[0]!.name, items },
  };
}

function parseItem(raw: unknown): MealItem | null {
  if (!isRecord(raw)) return null;
  const name = clean(raw.name, 60);
  const low = kcal(raw.kcal_low);
  const high = kcal(raw.kcal_high);
  if (!name || low === null || high === null) return null;
  return {
    name,
    portion: clean(raw.portion, 60),
    kcalLow: Math.min(low, high),
    kcalHigh: Math.max(low, high),
    doubt: clean(raw.doubt, 140) || null,
  };
}

function kcal(value: unknown): number | null {
  if (typeof value !== "number" || !Number.isFinite(value)) return null;
  return Math.round(Math.min(Math.max(value, 0), maxKcalPerItem));
}

/** One line of text without control characters, cut at a sane length. */
function clean(value: unknown, maxLength: number): string {
  if (typeof value !== "string") return "";
  const line = value.replace(/[\p{C}\s]+/gu, " ").trim();
  // Array.from keeps letters and emoji whole when cutting.
  return Array.from(line).slice(0, maxLength).join("").trim();
}

function isRecord(value: unknown): value is Record<string, unknown> {
  return typeof value === "object" && value !== null && !Array.isArray(value);
}
