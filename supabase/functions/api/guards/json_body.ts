/** The JSON object in a request, or null if it is anything else. */
export function parseObject(
  bytes: Uint8Array,
): Record<string, unknown> | null {
  try {
    const raw = JSON.parse(
      new TextDecoder("utf-8", { fatal: true }).decode(bytes),
    );
    return typeof raw === "object" && raw !== null && !Array.isArray(raw)
      ? raw
      : null;
  } catch {
    return null;
  }
}

export function isText(value: unknown, maxLength: number): value is string {
  return typeof value === "string" && value.trim() !== "" &&
    value.length <= maxLength;
}
