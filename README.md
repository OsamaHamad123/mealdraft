# Mealdraft

AI photo food log built with Flutter. **A personal demo, not client work. In progress.**

Take a photo of a meal, the AI writes a draft, you correct it and save it, then you chat about what you ate. The AI key never reaches the app.

Calories are rough estimates. Nothing here is medical or diet advice.

## Status

- [x] Project setup, theme (light and dark), navigation on phone and desktop, CI file
- [x] Photo to editable form, with a fake AI (saved answers for the sample photos; meals are kept only until the app closes)
- [ ] Server function with the real AI and cost limits
- [ ] Saving and history, offline
- [ ] Chat with streaming answers
- [ ] Error, retry, limit and report states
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

## How it is built

- [docs/PLAN.md](docs/PLAN.md): scope, cost limits, risks
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md): layers, server, security, decisions

`test/architecture` fails the build if a layer imports something it should not.

Fonts: Barlow, under the SIL Open Font License. Sample photos: CC0, sources in [assets/samples/SOURCES.md](assets/samples/SOURCES.md).
