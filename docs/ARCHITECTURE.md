# Mealdraft: system architecture

Status: **approved by Osama** (2026-12-10). Scope, screens and hours are in [PLAN.md](PLAN.md). This file says how it is built and why.

## 1. What the architecture must achieve

| Priority | Requirement | Target |
|---|---|---|
| 1 | Strangers can't spend real money | At most $5 in total, whatever happens |
| 2 | The link always shows something useful | Works with the AI off, the server paused, or no internet |
| 3 | Secrets stay on the server | No key in the app, git or logs |
| 4 | A client or developer can read the code in 15 minutes | Clear folders, one pattern everywhere |
| 5 | Fast enough to impress | Photo to draft in about 5 s; first chat words in about 2 s (measured in features 3 and 5) |

Expected load: tens of visitors a day. We do **not** design for thousands. Accounts, queues, caches and microservices would add work and prove nothing.

## 2. System overview

```mermaid
flowchart LR
  subgraph Device["Phone or browser"]
    UI[Screens + Cubits] --> Repo[Repositories]
    Repo --> DB[(Drift / SQLite<br/>meals, photos, chat)]
    Repo --> Sample[Sample answers]
  end
  Repo -- HTTPS --> API
  subgraph Supabase
    API["Edge Function 'api'"] --> Q[(Postgres<br/>counters, reports)]
  end
  API -- server key --> G[Gemini]
```

- **The device owns the data.** Meals, photos and chat live in a local database. It is the single source of truth, so history works offline with no sync code.
- **The server owns the risk.** It holds the key, counts usage, checks input, and calls the AI. It stores no meals and no photos.
- **Gemini is replaceable.** Only one server file knows its format.

## 3. Flutter app

### Layers

```
presentation  ->  domain  <-  data
Cubit, widgets    entities, interfaces    Drift, HTTP, sample
```

Domain is pure Dart. Presentation never imports data, and a feature may use only the *domain* of another feature. A test reads the imports and fails if someone breaks this.

```
lib/
  main.dart
  app/                 bootstrap, DI, router, shell
  core/
    theme/             colours, text, light and dark
    error/             Failure, Result
    network/           ApiClient, SSE parser
    database/          AppDatabase, tables, migrations
    image/             PhotoProcessor
    report/            AnswerReporter, used by the form and the chat
    widgets/           shared design-system widgets
  features/
    meal_draft/
      domain/          MealDraft, DraftItem, MealAnalyzer
      data/            RemoteMealAnalyzer, SampleMealAnalyzer, dto/
      presentation/    DraftCubit, pages/, widgets/
    journal/           Meal, MealRepository, JournalCubit, Today + History
    chat/              ChatExchange, JournalSummary, MealChat, ChatCubit
    about/             AboutPage, AiUsage, UsageCubit
```

**No use-case classes by default.** A class that only forwards a call teaches nothing. We add one only when logic joins two repositories, such as `JournalSummary` (journal + chat).

### State

One Cubit per screen flow, with `sealed` states so the compiler forces every case to be drawn.

```mermaid
stateDiagram-v2
  [*] --> Idle
  Idle --> Preparing: photo picked
  Preparing --> Analyzing: resized, metadata removed
  Analyzing --> Editing: draft ready
  Analyzing --> NotFood
  Analyzing --> LimitReached
  Analyzing --> Failed
  NotFood --> Editing: fill in by hand
  LimitReached --> Editing: fill in by hand
  Failed --> Analyzing: retry
  Failed --> Editing: fill in by hand
  Editing --> Saved
```

**Rule: every AI failure ends in an editable form.** The app stays useful without AI.

### Errors

Repositories return a small sealed `Result<T>` and never throw to the UI.

| Failure | User sees | Action |
|---|---|---|
| `Offline` | You're offline | Retry, fill in by hand |
| `Timeout` (30 s) | This is taking too long | Retry |
| `LimitReached(scope, resetsAt)` | Today's AI limit is used up | By hand, or open a sample |
| `PhotoRejected` | We can't read this photo | Choose another |
| `ServiceDown` | The AI is not available now | Retry, or open a sample |
| `Unexpected` | Something went wrong | Retry |

Retry is always the user's tap. Automatic retries on paid calls can spend twice.

### Sample mode

A sample answer must never pretend to describe the user's own photo.

- Bundled sample photos use the live AI when it is on. If it fails or a limit is full, they show saved answers, labelled "Sample answer, not live AI".
- The user's own photo at the limit gets the manual form, not an invented result.
- Chat offers fixed questions answered by plain Dart from the saved meals, with the same label.

### Local data

```mermaid
erDiagram
  MEALS ||--o{ MEAL_ITEMS : has
  MEALS ||--o| MEAL_PHOTOS : has
  MEALS {
    text id PK
    text name
    text type
    datetime eaten_at
    text note
    text origin "ai, sample or manual"
  }
  MEAL_ITEMS {
    text id PK
    text meal_id FK
    int position
    text name
    text portion
    int kcal_low
    int kcal_high
    bool needs_check
  }
  MEAL_PHOTOS {
    text meal_id PK
    blob jpeg
  }
  CHAT_EXCHANGES {
    text id PK
    text question
    text answer
    bool stopped
    bool is_sample
    datetime asked_at
  }
```

- Photos have their own table, so lists load without reading images.
- If Android closes the app while the camera is open, `retrieveLostData` recovers the photo. A half-typed form is not saved; that was planned and left out, because filling it again takes seconds.
- Editing opens the saved meal in the same form as a new one. Delete has no question first, because Undo brings back the meal and its photo.
- `drift_schemas/` keeps every version of the tables, so a migration can be tested from each old one.
- Drift streams update Today, History and totals automatically after a save.
- On the web the data lives in the browser, which may clear it. The About page says so. `web/drift_worker.js` and `web/sqlite3.wasm` are copied from the drift package; a test fails if they are from another version.
- The chat saves one row for each question with its answer. Failed answers are not saved.
- In a browser, all tabs share one open database. While a tab with an older version is open, a new version can't update the tables. Meals still work; the chat says that it is not being saved and how to fix it.
- Android backup is off, so meals and photos don't go to Google Drive.

### Photo processing

Decode at max 1024 px with Flutter's native decoder, then encode a new JPEG from the pixels. Metadata can't survive because only pixels are copied. A test proves a photo with GPS comes out with none. If the browser can't decode the file (some HEIC photos), the user gets `PhotoRejected`.

### Navigation and layout

`go_router` with a shell of 4 tabs: Today, History, Chat, About. Capture and Draft open above it. Real URLs, so a client can share `/chat`. Below 600 px: bottom bar. Above: side rail. From 1024 px: Today and the form use two columns. Opening a meal changes the address, so the browser's back button closes it.

### Dependencies

Checked together on Flutter 3.47.2: `flutter_bloc` 9, `get_it` 9, `go_router` 18, `equatable` 3, `drift` 2.36, `drift_flutter` 0.3, `image_picker` 1.2, `image` 4, `http` 1.6, `uuid` 4, `shared_preferences` 2.5, `material_ui` 1.13. Dev: `bloc_test` 10, `mocktail` 1, `very_good_analysis` 11.

`material_ui` is Flutter's Material library in its own package. `go_router` 18 already uses it, and mixing it with the old `flutter/material.dart` would give two different `Theme` classes.

Only Drift uses code generation. JSON and entities are written by hand: about 8 small classes don't justify `freezed`.

## 4. Server

One Edge Function named `api` with Hono for routes. Supabase recommends few large functions, which also means fewer cold starts.

```
supabase/
  functions/api/
    index.ts           entry, wires real dependencies
    app.ts             routes; receives dependencies, so tests pass fakes
    guards/            origin, key, size, quota
    ai/                AiProvider interface, gemini.ts, prompts/, schema.ts
  migrations/
contracts/             JSON examples tested by both Dart and TypeScript
```

### API

| Route | Input | Output |
|---|---|---|
| `POST /v1/analyze` | JPEG bytes | `result`: `meal`, `not_food` or `unclear`, plus the draft and uses left |
| `POST /v1/chat` | question, last 6 messages, meal summary | Event stream: `delta`, `done`, `error` |
| `POST /v1/report` | `photo` or `chat`, reason, answer text | 204 |
| `GET /v1/status` | none | AI on or off, photos and chats left, time of the reset |

Errors always look the same: `{ "code": "limit_reached", "scope": "device", "resetsAt": "..." }`. The app reads the code, never the text.

`contracts/` holds one example file per case. Dart and TypeScript tests read the same files, so the two sides can't drift apart silently.

### Order of checks for an AI call

```mermaid
sequenceDiagram
  participant A as App
  participant S as api
  participant P as Postgres
  participant G as Gemini
  A->>S: photo + install id
  S->>S: key, origin, size, JPEG bytes
  S->>P: consume_quota()
  alt limit reached, AI off, or database down
    S-->>A: coded error, no AI call
  else allowed
    S->>G: fixed prompt + schema, store=false
    G-->>S: JSON
    S->>S: validate and clamp
    S-->>A: draft
  end
```

If the counter can't be read, the AI is not called. **Failing closed** protects the money.

### Server data

| Table | Content | Kept |
|---|---|---|
| `quota_counters` | day, kind, scope, hashed id, count | 7 days |
| `usage_daily` | day, calls, errors, tokens in and out | Forever, no personal data |
| `answer_reports` | answer text, reason, time | 90 days |
| `app_settings` | `ai_enabled` switch | One row |

- Row security is on with **no policies**, so the public key can read and write nothing. Only the function can.
- `consume_quota()` checks device, IP and whole-app counters in one locked transaction. Two requests at the same moment can't both take the last slot.
- Device ids and IPs are stored only as keyed hashes. The hash changes daily, so people can't be followed across days.
- A report holds what the AI wrote, the reason and the time. Nothing links it to a sender, and the app says so before it sends. A chat answer can mention the user's meals, because the AI wrote about them.
- Reports have their own limit (10 a day per device, 30 per address, 200 in total), so a script can't fill the database. They also work while the AI is off.
- Old rows are deleted during the next counted request, not by a timer. If nobody uses the demo, they stay longer.
- If Gemini fails, the device gets its use back, but the whole-app count stays. That way failures can't be used to loop.

### AI design

- **Photo:** structured output, up to 8 items, each with name, portion, low and high kcal, and confidence. The server rejects broken JSON and clamps silly numbers (low above high, over 3,000 kcal per item).
- **Chat:** the *app* calculates totals and sends them. The model explains numbers, it does not add them up, because models make arithmetic mistakes.
- The meals are sent as plain text: the latest 30, totals for each day and the last 7 days, and the highest and lowest meal. `contracts/chat_journal.txt` is an example; the app's tests and the AI evaluation use the same file.
- **Stop** closes the connection, and the server then stops the AI. The use stays counted, so stopping can't be used to get free questions.
- **Prompt injection:** meal names and text in photos are passed as marked data. The model has no tools, so the worst case is a strange sentence.
- **Boundaries:** no medical, diet or weight-loss advice; it says so and suggests a professional.
- **Prompts are versioned files**, reviewed like code.
- **Evaluation set:** 12 photos (meals, not food, dark, several plates) with expected items. A script runs them on the real AI and prints a score before any prompt change. This is also the "5 example inputs" promise of the Upwork service.

## 5. Security

| Threat | Protection | What is left |
|---|---|---|
| Key stolen from the app | Key exists only in server secrets | None in the app |
| Script calls our API many times | Device, IP, whole-app limits, then the $5 prepay | Demo in sample mode until tomorrow |
| User clears the browser to reset the limit | IP and whole-app limits | Accepted |
| Huge or fake image | Size limit while reading, JPEG check | None |
| Our API used as a free general chatbot | Fixed prompt, short input and output, meals only | Small |
| Private data in photos | Metadata removed, nothing stored by us, not logged | Google keeps short abuse logs; stated in About |
| Secret pushed to git | `gitleaks` in CI, `.env` ignored | Small |

Origin checks stop other websites, not scripts. They are a convenience, not the protection. No CAPTCHA in version 1, because it hurts the first minute; we add Turnstile if abuse appears.

## 6. Environments

| | AI | Server | Use |
|---|---|---|---|
| `sample` | Saved answers | None | Daily work, widget tests, features 1-2 |
| `local` | Fake or real | Deno on this computer | Server work |
| `live` | Real | Supabase | Public link and APK |

Chosen with `--dart-define-from-file`. App config holds only the server address and the **publishable** key, which is public by design.

Local server tests run the same SQL in PGlite (Postgres inside Node) instead of Docker images, because drive C has little space.

Deploying the server, by hand:

```
supabase db push --remote=xbpuiwqonircbgscebmr
supabase functions deploy api --remote=xbpuiwqonircbgscebmr --use-api
```

Checked on the deployed server, because the local one can't show these:

- **Parallel use:** 8 calls at the same moment with a limit of 5: exactly 5 passed. Again with real photos: 6 at once with 3 uses left, 3 reached the AI and 3 were refused.
- **Caller address:** Supabase sets `cf-connecting-ip` itself. A caller who sends a false one is refused, and a false `x-forwarded-for` is ignored.
- **Streaming:** words reach Flutter web and Android in pieces while the AI still writes, and a stopped answer stops on the server too.
- **Speed on the free Gemini key:** the first words came after 0.5 s at best and after 25 s or never at worst, because Google serves free keys last. The target of 2 s must be measured again on the paid key.
- **Refused uploads:** the gateway holds our answer until the upload is read, so `readBody` reads and drops the rest, up to 20 MB.

## 7. Testing

| Level | What | About |
|---|---|---|
| Unit (Dart) | Domain rules, totals, JSON, SSE parser, photo metadata | 50 |
| Cubit | Every state and failure | 35 |
| Widget | Each screen state, large text, keyboard, light and dark | 30 |
| Database | Save, restore, migration | 10 |
| Server (Deno) | Guards, quotas in parallel, AI errors, streaming | 35 |
| End to end | Photo to saved meal to chat, with the fake AI | 1-2 |
| AI evaluation | 12 real photos, run by hand | Not in CI, costs money |

Counts are a guide, not a goal.

## 8. CI and release

On each push: format, analyze, Dart tests, Deno tests, `gitleaks`, web build. CI never uses the real key. The server is deployed by hand. The web demo is rebuilt by GitHub after every push to main.

- **Web:** GitHub Pages at `osamahamad123.github.io/mealdraft`: free, HTTPS, no extra account.
- **APK:** signed, attached to a GitHub release. The signing key stays outside git.
- **Daily check:** a scheduled job calls `/v1/status`. It warns us if the server is down and creates some activity, but Supabase doesn't promise that this prevents a pause. Sample mode is the real answer.

## 9. Decisions

| # | Decision | Instead of | Why |
|---|---|---|---|
| D1 | Meals stay on the device | Accounts + cloud sync | Client starts in one click; no private data on our server |
| D2 | Feature-first Clean Architecture, no empty use cases | Full ceremony, or no layers | Professional but readable |
| D3 | Cubit with sealed states | Bloc events, Riverpod | Simple flows; the compiler catches missing states |
| D4 | Drift | Hive, SharedPreferences | Real queries, streams, tested migrations, works on web |
| D5 | Supabase Edge Function, one `api` | Firebase Functions, several functions | Matches the Upwork service; free; fewer cold starts |
| D6 | Paid Gemini `gemini-3.5-flash-lite` behind `AiProvider` | Free tier, other models | Google's terms for European users; low price; replaceable |
| D7 | Three quota levels + $5 prepay, fail closed | Device limit only | Device limits are easy to reset |
| D8 | Honest sample mode and manual form | Fake results, or an error page | Link always works and never misleads |
| D9 | Our own error codes and stream format | Passing Gemini's through | Changing provider doesn't change the app |
| D10 | The app does the maths, the AI explains | AI adds calories | Correct totals |
| D11 | No analytics or crash service in v1 | Firebase Analytics, Crashlytics | Privacy; server counters are enough |
| D12 | GitHub Pages for the web link | Firebase Hosting, Vercel | Changed in feature 7: no extra account, built by GitHub on every push. Without rewrites, a refreshed link is served by a copy of index.html as 404.html |

## 10. If it became a real product

Accounts and cloud sync, Turnstile and App Check, a nutrition database to replace AI calorie guesses, crash reporting, staging, and paid Supabase so it never pauses. The README will list these, because knowing what was left out on purpose is part of the work.

## 11. To prove early

Three assumptions get a small test before we build on them:

1. Gemini accepts an inline photo together with a JSON schema in one call (feature 3, first hour).
2. Streaming reaches Flutter web word by word through Supabase (feature 5, first hour). **Proven.**
3. Drift keeps data after reload in Chrome and Safari (feature 4, first hour). **Chrome engine: proven.** Safari: not tested, we have no Mac.
