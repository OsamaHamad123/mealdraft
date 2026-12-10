import type { ChatQuestion, ChatTurn } from "../ai/provider.ts";
import {
  maxAnswerChars,
  maxHistory,
  maxJournalChars,
  maxQuestionChars,
} from "../limits.ts";
import { isText, parseObject } from "./json_body.ts";

/**
 * Null when anything is missing, too long or of the wrong type. Nothing is
 * cut silently: our app respects these limits, so a longer text is not ours.
 */
export function parseChatRequest(bytes: Uint8Array): ChatQuestion | null {
  const raw = parseObject(bytes);
  if (!raw) return null;
  const { question, history, journal } = raw;
  if (!isText(question, maxQuestionChars)) return null;
  if (!isText(journal, maxJournalChars)) return null;
  if (!Array.isArray(history) || history.length > maxHistory) return null;

  const turns: ChatTurn[] = [];
  for (const item of history) {
    const { role, text } = (item ?? {}) as Record<string, unknown>;
    if (role !== "user" && role !== "assistant") return null;
    if (!isText(text, maxAnswerChars)) return null;
    turns.push({ role, text });
  }
  return { question, history: turns, journal };
}
