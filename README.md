# Mealdraft

Take a photo of a meal. The AI writes a draft, you correct it and save it, then you chat about what you ate.

**A personal demo by Osama Hamad, not client work.** It shows how to add AI photo and chat features to a Flutter app without putting the AI key in the app or leaving the bill open.

**[Try it in the browser](https://osamahamad123.github.io/mealdraft/)**. To keep the demo free, its live AI is switched off: the sample photos and suggested questions get answers marked as samples. The video shows the live AI.

![From a photo to an editable draft, then chat](docs/screenshots/overview.png)

Calories are rough estimates. Nothing here is medical or diet advice.

## What it does

- **Photo to form.** The AI fills in the meal, portions and calorie ranges. Everything stays editable, and items it is unsure about are marked "Check this".
- **Chat with streaming answers.** Questions about saved meals. The answer appears while the AI writes it, with a stop button. The app does the maths and the AI only explains it.
- **Works without AI.** Offline, over the limit or with the server down, you can still fill in meals by hand. Sample answers are always labelled as samples.
- **Meals stay on the device**, with history, edit, delete and undo.
- **Android, phone web and desktop web**, light and dark.

| Desktop | Chat | Limits and errors |
|---|---|---|
| ![Desktop](docs/screenshots/desktop.png) | ![Chat](docs/screenshots/chat.png) | ![Errors](docs/screenshots/errors.png) |

[Video, 48 seconds, no sound](docs/mealdraft-demo.mp4). The AI answers are real; the waiting time is shortened.

## How the key and the money are protected

- The key exists only in the server's secrets. The app knows a public key that can read nothing.
- Every AI call is counted first, in one database transaction: per device, per address and for the whole app. If the counter can't be read, the AI is not called.
- Photos are made smaller, lose their location and camera details on the device, and are never stored on the server.
- Prompts, model and answer length are fixed on the server, so the route can't be used as a free general chatbot.

Flutter, Cubit, Drift, go_router | Supabase Edge Function (Deno, Hono), Postgres | Gemini 3.5 Flash-Lite

## Tested

- 242 app tests: rules, every screen state, both themes, double-size text, small phone to desktop, database migration.
- 42 server tests, on a real Postgres in memory: limits with parallel calls, permissions, broken AI answers, streaming and stop.
- The real AI, with fixed examples: 12 of 12 chat questions passed. Of 12 photos, 9 or 10 passed per run; Google did not answer 1 or 2 of them, and one pizza is always misread. Details in [eval/README.md](eval/README.md).
- The first visit on the web takes about 6 to 12 seconds to open, at 9 to 20 Mbit/s. A loading screen shows within 0.3 s.
- The signed APK ran on an Android 17 emulator: a real photo draft, saving, a chat answer, the report form and the uses left.
- Not tested: Safari, iOS and a physical Android phone.

## Run it

Needs Flutter 3.47.2. No key and no server: the app then uses saved sample answers.

```
flutter pub get
flutter run -d chrome
flutter test
```

<details>
<summary>With the server on your computer</summary>

Needs [Deno](https://deno.com), no Docker:

```
cd supabase/functions/api
deno task local
```

and in a second terminal:

```
flutter run -d chrome --web-port 8123 --dart-define-from-file=config/local.json
```

Without a Gemini key in `supabase/functions/.env`, every photo gets the same fake answer. Server tests: `deno task test`. With a key, `deno task eval` and `deno task eval-chat` ask the real AI.

</details>

<details>
<summary>Build the web version and the APK</summary>

```
flutter build web --release --dart-define-from-file=config/live.json
node tool/serve_web.mjs

flutter build apk --release --split-per-abi --dart-define-from-file=config/live.json
```

`config/live.json` names the deployed server and its public key, which every copy of the app contains. The APK is signed with the key in `android/key.properties`; without that file it gets the debug key.

`python tool/make_icons.py` draws the app icon. After changing a table in `lib/core/database`, run `dart run build_runner build`, raise `schemaVersion`, then `dart run drift_dev make-migrations`.

</details>

## How it is built

- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): layers, server, security, and the reason for each decision
- [docs/PLAN.md](docs/PLAN.md): scope, cost limits, risks

Feature-first Clean Architecture. A test fails the build if a layer imports something it should not.

**Left out on purpose:** accounts, cloud sync, a nutrition database and crash reporting. A real product would need them.

Fonts: Barlow, SIL Open Font License. Sample photos: CC0, [sources](assets/samples/SOURCES.md).
