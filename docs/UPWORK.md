# Facts for the Upwork profile

For the service "AI chat, photo or voice feature added to your Flutter app". Only facts that were checked. Last update: 2026-12-11.

## How to call it

"Personal demo project". Never client work: nobody ordered or paid for it. The app and the README say so too.

## What it shows

| Promise in the service | Where to see it |
|---|---|
| AI photo feature | A meal photo becomes a form that can be edited |
| AI chat feature | Streaming answers about saved meals, with a stop button |
| The key is safe | It exists only in the server's secrets, never in the app or git |
| Costs are limited | Daily limits per device, per address and for the whole app |
| Calm error states | Offline, timeout, limit, AI not available, unclear photo |
| 5 example inputs | 12 photos and 12 questions, checked with the real AI |

**Voice is not in this demo.** Don't use the demo as proof for voice.

## Numbers

- 242 app tests and 42 server tests, all passing.
- Photo evaluation with the real AI: 9 to 10 of 12 passed per run, 1 or 2 got no answer from Google, 1 was wrong (a pizza).
- Chat evaluation with the real AI: 12 of 12 passed. Outside the evaluation it once gave today's meals when asked about yesterday; see [eval/README.md](../eval/README.md). The app says that the AI can be wrong.
- Estimated price with the paid key: about $0.0007 per photo, from the tokens that were measured.
- Speed on the free key: a photo usually takes 1 to 5 s, sometimes more than 15 s. First chat words: 0.5 s to 25 s. **Measure again with the paid key before promising a speed.**
- First visit on the web: 6 to 12 s until the app opens (9 to 20 Mbit/s, on this computer). **Measure again at the real address.** Open the link before sending it to a client, and don't promise a fast first load.
- About 6,000 lines of app code and 1,400 of server code, without generated files and tests.

## Hours

- The plan estimated 31 to 39 hours of normal work.
- The git history covers two days: 2026-12-10, from 15:27, and 2026-12-11. Most of the code was written with an AI coding assistant (Claude Code), and Osama made the decisions and approved each step.
- So don't write "built in 35 hours", and don't promise a client this speed. Review, real devices and a client's own code take longer.

## Links

| | Status |
|---|---|
| Web demo | https://osamahamad123.github.io/mealdraft/ The live AI is switched off there (see below), so it shows marked sample answers |
| Source code on GitHub | https://github.com/OsamaHamad123/mealdraft |
| APK | Built and signed, tried on an emulator, not published yet |
| Upwork portfolio | Published on 2026-12-11 with 3 images, the demo link and the video link |

## Not checked

Safari, iOS, a physical Android phone (the signed APK ran on an emulator), and many users at the same time (only short bursts of parallel calls were tested).

## Portfolio text

Title: **Mealdraft: AI Photo & Chat in a Flutter App (Personal Demo)**

Role: Flutter developer, solo personal project

> Personal demo, not client work. Take a photo of a meal and the AI fills in an editable form with portions and calorie ranges. Then ask questions about your saved meals: the answer streams in, with a stop button.
>
> - The AI key stays on a Supabase server, never in the app
> - Daily limits per device and for the whole app cap the cost
> - Calm states for offline, limits and AI errors
> - 242 app tests and 42 server tests
>
> Flutter, Cubit, Drift, Supabase Edge Functions, Gemini. The video shows the live AI. The web demo shows marked sample answers, and the code is on GitHub.

Skills: Flutter, Dart, Supabase, API Integration, Gemini API.

Media, in this order: `docs/screenshots/overview.png` (cover), `docs/mealdraft-demo.mp4`, `docs/screenshots/desktop.png`, `docs/screenshots/errors.png`, then the two links.

## Live AI on the public link

Switched off on 2026-12-11. Osama decided not to pay for Gemini for now, and Google's terms don't allow the free key for a public app with users in Europe. The live AI worked on the public link before that (a real photo draft and chat answer, checked the same day).

- The key stays in the server's secrets. Nothing is sent to Google while the switch is off.
- Turn it on again for a client call, after the paid tier is on:
  `supabase db query --remote=xbpuiwqonircbgscebmr "update public.app_settings set ai_enabled = true"`
- Say it plainly to clients: the link shows sample answers, and the video shows the live AI.

## If the paid tier is turned on later

1. $5 prepaid, auto-reload **off**.
2. Turn the switch on (above).
3. Run both evaluations again with the paid key and update the numbers here.
4. Open the link and the APK on a real phone.
