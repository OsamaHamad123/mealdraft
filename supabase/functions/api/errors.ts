import type { Context } from "hono";

export type ErrorCode =
  | "limit_reached"
  | "photo_rejected"
  | "ai_unavailable"
  | "forbidden"
  | "bad_request"
  | "not_found"
  | "unexpected";

export type LimitScope = "device" | "ip" | "app";

const statusOf = {
  limit_reached: 429,
  photo_rejected: 422,
  ai_unavailable: 503,
  forbidden: 403,
  bad_request: 400,
  not_found: 404,
  unexpected: 500,
} as const satisfies Record<ErrorCode, number>;

/** The app reads the code and chooses the words itself. */
export function errorResponse(
  c: Context,
  code: ErrorCode,
  extra: { scope?: LimitScope; resetsAt?: string } = {},
) {
  return c.json({ code, ...extra }, statusOf[code]);
}
