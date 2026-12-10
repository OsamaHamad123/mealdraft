# Mealdraft

AI photo food log built with Flutter. **A personal demo, not client work. In progress.**

Take a photo of a meal, the AI writes a draft, you correct it and save it, then you chat about what you ate. The AI key never reaches the app.

Calories are rough estimates. Nothing here is medical or diet advice.

## Status

- [x] Project setup, theme (light and dark), navigation on phone and desktop, CI file
- [x] Photo to editable form, with a fake AI (saved answers for the sample photos)
- [x] Server function with the real AI and cost limits, deployed on Supabase
- [x] Saving and history on the device, offline: edit, delete, undo
- [x] Chat about the saved meals: streaming answers, stop, suggested questions that also work without AI
- [x] Error, retry and limit states, "Report this answer", and the AI uses left today
- [ ] Web link, APK, screenshots and video

## Run it

Needs Flutter 3.47.2.

```
flutter pub get
flutter run -d chrome
flutter test
```

To check the release web build, including direct links such as `/chat`:

```
flutter build web --release
node tool/serve_web.mjs
```

By default the app uses saved sample answers and needs no server. To run the real server on your computer (needs [Deno](https://deno.com), no Docker):

```
cd supabase/functions/api
deno task local
```

and in a second terminal:

```
flutter run -d chrome --web-port 8123 --dart-define-from-file=config/local.json
```

`config/live.json` points at the deployed server instead. The key in it is the publishable one, which every copy of the app contains; the database refuses it.

Without a Gemini key in `supabase/functions/.env`, the local server gives every photo the same fake answer. Server tests: `deno task test`. Photo evaluation: [eval/README.md](eval/README.md). Chat evaluation: `deno task eval-chat` asks 12 fixed questions, such as diet advice, a meal that is not in the log, and a trap inside a meal name.

## How it is built

- [docs/PLAN.md](docs/PLAN.md): scope, cost limits, risks
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): layers, server, security, decisions

After changing a table in `lib/core/database`, run `dart run build_runner build`, raise `schemaVersion`, then `dart run drift_dev make-migrations`.

`test/architecture` fails the build if a layer imports something it should not.

Fonts: Barlow, under the SIL Open Font License. Sample photos: CC0, sources in [assets/samples/SOURCES.md](assets/samples/SOURCES.md).
