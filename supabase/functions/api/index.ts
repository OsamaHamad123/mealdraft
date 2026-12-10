import { gemini } from "./ai/gemini.ts";
import { createApp } from "./app.ts";
import { Quota, supabaseSql } from "./guards/quota.ts";

function required(name: string): string {
  const value = Deno.env.get(name);
  if (!value) throw new Error(`Missing secret: ${name}`);
  return value;
}

// Supabase gives each function these three. We add only GEMINI_API_KEY and
// ALLOWED_ORIGINS.
const secretKey = (JSON.parse(required("SUPABASE_SECRET_KEYS")) as {
  default: string;
}).default;
const publishableKeys = Object.values(
  JSON.parse(required("SUPABASE_PUBLISHABLE_KEYS")) as Record<string, string>,
);
const geminiKey = Deno.env.get("GEMINI_API_KEY");

const app = createApp({
  quota: new Quota(supabaseSql(required("SUPABASE_URL"), secretKey)),
  ai: geminiKey ? gemini(geminiKey) : null,
  publishableKeys,
  allowedOrigins: (Deno.env.get("ALLOWED_ORIGINS") ?? "")
    .split(",").map((origin) => origin.trim()).filter(Boolean),
  // Saves one more secret to manage. The hash can't be turned back into it.
  hashSecret: secretKey,
});

Deno.serve(app.fetch);
