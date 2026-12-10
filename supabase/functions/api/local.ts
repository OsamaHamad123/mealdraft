// Runs the same server on this computer: real SQL, no Docker, no cloud.
//
//   deno task local          (from supabase/functions/api)
//
// Without GEMINI_API_KEY in supabase/functions/.env it uses a fake AI that
// gives every photo the same answer.
import { gemini } from "./ai/gemini.ts";
import { createApp } from "./app.ts";
import { Quota } from "./guards/quota.ts";
import { openDatabase, sqlAs } from "./testing/database.ts";
import { FakeAi } from "./testing/fakes.ts";

const key = Deno.env.get("GEMINI_API_KEY");
const app = createApp({
  quota: new Quota(sqlAs(await openDatabase())),
  ai: key ? gemini(key) : new FakeAi(),
  publishableKeys: ["local"],
  allowedOrigins: ["http://localhost:8123", "http://127.0.0.1:8123"],
  hashSecret: crypto.randomUUID(),
});

console.log(key ? "AI: Gemini (costs money)" : "AI: fake, same answer always");
Deno.serve({ port: 8124 }, app.fetch);
