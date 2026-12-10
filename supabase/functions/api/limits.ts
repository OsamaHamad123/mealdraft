/** Every number that protects money, in one place. */
export const dailyLimits = {
  photo: { device: 5, ip: 15, app: 60 },
  chat: { device: 15, ip: 45, app: 150 },
  /** Costs no money, but a script must not fill the database. */
  report: { device: 10, ip: 30, app: 200 },
} as const;

export type UseKind = keyof typeof dailyLimits;
/** The uses that cost money. */
export type AiKind = Exclude<UseKind, "report">;

export const maxPhotoBytes = 600 * 1024;
export const maxPhotoSide = 1024;

/** Below the app's own 30 s, so the user gets our answer, not a cut line. */
export const aiTimeoutMs = 25_000;

/** A question with the last messages and up to 30 meals. */
export const maxChatBytes = 64 * 1024;
/** One answer. A letter can need up to four bytes. */
export const maxReportBytes = 20 * 1024;
export const maxQuestionChars = 500;
export const maxHistory = 6;
export const maxAnswerChars = 4000;
export const maxJournalChars = 12_000;

/** How much of a refused upload is read and dropped before giving up. */
export const maxDroppedBytes = 20 * 1024 * 1024;
