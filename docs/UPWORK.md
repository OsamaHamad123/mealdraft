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

- 240 app tests and 42 server tests, all passing.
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
| Web demo | https://osamahamad123.github.io/mealdraft/ (checked 2026-12-11: real photo draft and chat answer) |
| Source code on GitHub | https://github.com/OsamaHamad123/mealdraft |
| APK | Built and signed, tried on an emulator, not published yet |

## Not checked

Safari, iOS, a physical Android phone (the signed APK ran on an emulator), and many users at the same time (only short bursts of parallel calls were tested).

## Text ideas

Title: **Mealdraft: AI photo and chat in a Flutter app (personal demo)**

> A demo I made to show how I add AI to Flutter apps. Take a photo of a meal and the AI fills in a form you can edit. Then ask questions about your meals and watch the answer appear as the AI writes it. The AI key stays on the server, daily limits protect the budget, and the app still works when the AI is down. Personal project, not client work.

Skills: Flutter, Dart, Supabase, AI integration, Gemini API, REST API.

## Before showing it to clients

1. Osama turns on the paid Gemini tier: $5 prepaid, auto-reload **off**. Google's terms don't allow the free key for a public app with users in Europe, and free content may be used by Google.
2. ~~GitHub repository and web address~~ done on 2026-12-11, and the server accepts the address.
3. Run both evaluations again with the paid key and update the numbers here.
4. Open the link and the APK on a real phone.
