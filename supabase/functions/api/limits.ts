/** Every number that protects money, in one place. */
export const dailyLimits = {
  photo: { device: 5, ip: 15, app: 60 },
  chat: { device: 15, ip: 45, app: 150 },
} as const;

export type AiKind = keyof typeof dailyLimits;

export const maxPhotoBytes = 600 * 1024;
export const maxPhotoSide = 1024;

/** Below the app's own 30 s, so the user gets our answer, not a cut line. */
export const aiTimeoutMs = 25_000;

/** A question with the last messages and up to 30 meals. */
export const maxChatBytes = 64 * 1024;
export const maxQuestionChars = 500;
export const maxHistory = 6;
export const maxAnswerChars = 4000;
export const maxJournalChars = 12_000;

/** How much of a refused upload is read and dropped before giving up. */
export const maxDroppedBytes = 20 * 1024 * 1024;
