import type { AnswerReport } from "./quota.ts";
import { maxAnswerChars } from "../limits.ts";
import { isText, parseObject } from "./json_body.ts";

export function parseReport(bytes: Uint8Array): AnswerReport | null {
  const raw = parseObject(bytes);
  if (!raw) return null;
  const { kind, reason, answer } = raw;
  if (kind !== "photo" && kind !== "chat") return null;
  if (reason !== "wrong" && reason !== "harmful" && reason !== "other") {
    return null;
  }
  return isText(answer, maxAnswerChars) ? { kind, reason, answer } : null;
}
