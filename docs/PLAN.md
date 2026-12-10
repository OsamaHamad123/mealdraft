# Plan: AI photo food log (personal demo)

Status: **waiting for Osama's OK** (2026-12-10). No app code until then.

## 1. Goal

A client opens a link, tries a sample meal photo, and within a minute sees what the Upwork service sells: photo to editable form, chat with streaming answers, key on the server, limits, and calm error states. Always labelled "personal demo", never client work.

**Why food and not receipts:** everyone has a meal to photograph, a meal photo rarely contains private data, and fitness posts asked for this mix. Food trackers are a crowded market, but we sell the integration, not the tracker. The README will say the same flow fits receipts, labels or documents.

## 2. Name

| Name | Why | Note |
|---|---|---|
| **Mealdraft** (recommended) | The AI writes a *draft*, the user corrects it. That is the honest idea of the app. | No match in US App Store search |
| Platescript | A plate becomes text | No match |
| Bluerim | From the enamel-plate look | No match, but says nothing about the app |

Rejected: Platenote and MealPrint (apps exist), Forklog (a known crypto news site). App Store search is not a trademark check; fine for a demo.

## 3. Screens

1. **Today** (home): meals of the day, rough total as a range, big "Add meal" action.
2. **Capture**: camera, gallery, or one of 4 bundled sample photos (so a client at a desktop can try it with no photo).
3. **Draft**: photo beside an editable form: meal name, items, portion, kcal range per item, meal type, time, note. Items the AI is unsure about are marked "Check this".
4. **History**: past days, open, edit, delete with undo.
5. **Chat**: questions about saved meals, streaming answer, stop button, suggested questions, "Report this answer".
6. **About & limits**: how it works, privacy, "rough estimates, not medical or diet advice", uses left today.

Phone: bottom navigation. Desktop web: side rail, list and detail side by side.

## 4. Look

Enamelware: white plate, cobalt rim, one egg-yolk accent; dark mode is navy enamel. The draft form looks like a kitchen order ticket, with item lines and aligned numbers. No green-leaf health look. Neutral wording: no weight goals, no "good/bad" food, no streaks.

## 5. Features in build order

Each one ends with tests, a run, a screenshot for Osama, and a local commit.

| # | Feature | Done when | Hours |
|---|---|---|---|
| 1 | Project setup, theme, navigation shell, CI file | Empty app runs on Android and web, light and dark; analyze + test pass | 3-4 |
| 2 | Photo to editable form, fake AI | Sample photo gives a draft, user edits it; no key or internet needed | 5-6 |
| 3 | Server function with real AI, quotas | Real photo gives a real draft; limit and oversize tests pass | 5-7 |
| 4 | Saving and history | Meals survive restart and work offline | 4-5 |
| 5 | Chat with streaming | Answer streams, stop works, uses only saved meals | 5-6 |
| 6 | Error, retry, unsure, limit, report states | Every state can be opened and is tested | 3-4 |
| 7 | Web build, APK, README, screenshots, silent video, `UPWORK.md` | Ready to publish on Osama's OK | 4-5 |
| | **Total** | | **29-37** |

This is above the earlier 25-35 h estimate because quotas and sample mode are real work. If time is short, stop after feature 4 plus a small 6 and 7 (about 21-26 h): photo only, chat later.

**Not in version 1:** accounts, cloud sync, voice, barcode, paywall, Arabic UI, iOS build, store release.

## 6. Stack

- Flutter 3.47.2, `flutter_bloc` (Cubit), `get_it`, `go_router`, `equatable`, strict lints.
- **Drift** (SQLite) for meals: works on Android and web, typed queries, migrations.
- `image_picker` + image re-encoding on the device.
- `http` for the server calls; plain server-sent events for streaming.
- Supabase: one Edge Function project and one small Postgres table for counters.
- Tests: `flutter_test`, `bloc_test`, `mocktail`; Deno tests for the server.

## 7. Architecture

```
lib/
  app/            router, DI, theme
  core/           errors, network, shared widgets
  features/
    meal_draft/   data / domain / presentation   photo -> form
    journal/      data / domain / presentation   today, history
    chat/         data / domain / presentation
    about/
supabase/functions/  analyze-meal, meal-chat, report-answer, _shared
```

- The app depends on `MealAnalyzer` and `MealChat` interfaces. Fake and real versions plug in through `get_it`, so feature 2 works before any key exists and sample mode reuses the same code.
- Domain has no Flutter or Supabase imports; a test enforces it.
- Meals stay **on the device only**. Chat sends a short text summary of recent meals, never photos.

## 8. Server and AI

**Provider: Google Gemini, model `gemini-3.5-flash-lite`, paid tier.** Checked in Google's docs on 2026-12-10:

- Accepts images, supports structured JSON output, and thinking is "minimal" by default. No shutdown date announced.
- $0.30 per 1M input tokens, $2.50 per 1M output tokens (includes thinking).
- The free tier exists, but **must not be used for the public link**: Google's terms allow only paid services for apps offered to users in the EEA, UK or Switzerland, and free-tier content is used to improve Google products and may be read by human reviewers. Paid content is not used for that.
- Google does not publish the free daily number for this model; it is shown only in AI Studio. So the blogs' 20 to 1,500 can't be settled, and we don't depend on it.
- The free tier is fine for our own testing with the sample photos.
- Google requires that the app is not aimed at, or likely used by, under-18s. We add an 18+ line to the first-run notice.
- Google's new API **stores requests by default** (55 days on paid). We send `store: false`. Google still keeps short abuse-detection logs; the privacy text will say so.

**Request path**

1. App resizes the photo to max 1024 px and re-encodes it as JPEG, which drops EXIF and GPS data.
2. Function checks origin, size, type and quotas, **before** any AI call. Counters go up atomically in one SQL function.
3. Function calls Gemini with a fixed prompt and JSON schema. The client can never send its own system prompt or choose the model.
4. Function validates the JSON and returns it. Photos are never written to disk, database or logs.

"Not food" and "can't tell" are valid answers, not errors. Text inside a photo or a meal name is treated as data, not instructions.

## 9. Cost limits

| Limit | Value |
|---|---|
| Per device per day | 5 photos, 15 chat messages |
| Per IP per day (stored as a salted hash) | 15 photos, 45 chat messages |
| **Whole app per day** | **60 photos, 150 chat messages** |
| Photo upload | 1024 px, 600 KB; server rejects more |
| Chat input | 500 characters, last 6 messages, 30 meals |
| Max output | 1,500 tokens photo, 500 tokens chat |
| Kill switch | one server setting turns on sample mode for everyone |

**Estimated cost:** about $0.002 per photo and $0.0015 per chat message (our token estimate; measured in feature 3). If strangers used the full daily limit at maximum length every day: about $0.60 a day, $18 a month. Normal demo traffic: cents.

**Hard stop outside our code:** Google prepay, $5 minimum, **auto-reload off**. When the $5 is gone the calls stop. Credits expire after 12 months and are not refundable.

The device limit can be bypassed by clearing the browser; that is expected. The whole-app limit and the $5 are the real protection.

When any limit is hit, the app switches to sample answers with a visible "Sample answer, not real AI" label.

## 10. Risks

| Risk | What we do |
|---|---|
| Supabase pauses free projects after about a week of low activity, so the link would break for a client | App falls back to labelled sample mode if the server is unreachable; a scheduled check keeps watch |
| Free Supabase allows 2 active projects | One slot is free now. Use a **separate organization**, because usage quota is shared inside one, and demo traffic must not affect `yawmi` |
| Wrong calories | Ranges, "Check this" marks, everything editable, clear notice |
| Slow first load of Flutter web | Loading screen, small assets, measure it in feature 7 |
| Camera differs on web | File picker and sample photos always available |
| Drive C has 3.5 GB free | Gradle, pub cache and temp files go to F: for this project |
| Photo rights | Sample photos are Osama's own or CC0, with sources listed |
| "Did AI write this?" | Small readable commits that explain decisions, so Osama can explain every part |

## 11. Needs Osama

1. OK on the concept and the name.
2. At feature 3: create the Gemini key himself and put it in the server secrets. Prepay ($5) only before the public link.
3. Later, each asked separately: Supabase project, GitHub repository, web hosting, anything on Upwork.
