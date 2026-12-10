import { encodeHex } from "@std/encoding/hex";
import type { Context } from "hono";

const uuid = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** The random id that the app makes on first start, or null if malformed. */
export function installIdOf(c: Context): string | null {
  const id = c.req.header("x-install-id");
  return id && uuid.test(id) ? id.toLowerCase() : null;
}

/**
 * Cloudflare sets its own header and overwrites what the caller sent.
 * X-Forwarded-For is the fallback, and a caller can fake it. That is fine:
 * the whole-app limit and the prepaid credit don't depend on the address.
 */
export function ipOf(c: Context): string {
  return c.req.header("cf-connecting-ip") ??
    c.req.header("x-forwarded-for")?.split(",")[0]?.trim() ??
    "unknown";
}

/**
 * A keyed hash that is different every day. The database can count a device
 * without knowing it, and nobody can be followed from one day to the next.
 */
export async function dailyHash(
  secret: string,
  scope: "device" | "ip",
  value: string,
  now: Date,
): Promise<string> {
  const text = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    text.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const day = now.toISOString().slice(0, 10);
  const hash = await crypto.subtle.sign(
    "HMAC",
    key,
    text.encode(`${day}|${scope}|${value}`),
  );
  return encodeHex(hash);
}

/** Counters use UTC days, so they restart at the next UTC midnight. */
export function nextReset(now: Date): string {
  return new Date(
    Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), now.getUTCDate() + 1),
  ).toISOString();
}
