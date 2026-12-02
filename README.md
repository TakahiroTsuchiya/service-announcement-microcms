# service-announcement-ios-microcms-template (2026 revision)

**English** | [日本語](README.ja.md)

A SwiftUI app that lists announcements managed in microCMS (iOS 18.7.12+ / macOS 14.8.9+, Swift 6). No external dependencies. The macOS target is only checked to build (screens are checked on iOS only).

An **Android version** (Kotlin, Jetpack Compose, Material 3, Android 11+) that uses the same microCMS service is in `android/`.

Based on [TomoyaOnishi/service-announcement-ios-microcms-template](https://github.com/TomoyaOnishi/service-announcement-ios-microcms-template) (2023, MIT). This revision lets you **change category colors, order and visibility, and the English text, from the CMS**.

| Japanese | English | Dark |
|---|---|---|
| <img width=240 src="docs/evidence/screenshots/final/list-ja-light.png"> | <img width=240 src="docs/evidence/screenshots/final/list-en-light.png"> | <img width=240 src="docs/evidence/screenshots/final/list-ja-dark.png"> |

## Features

- Announcement list and detail, pagination, filtering by category
- Change category names, colors, order and visibility **in the admin UI only** (no rebuild; the app picks up changes on the next fetch)
- Badge text switches between white and black depending on the background color (WCAG contrast ratio)
- Titles, bodies, category names and buttons in English or Spanish when the device is set to that language. An empty Spanish field falls back to English, and an empty English field to Japanese
- Pin an announcement to the top of the list (`isPinned`)
- Refetch on launch, on pull-to-refresh, when the app returns to the foreground, and with "Reload" after a failure
- Loading, error and empty states
- Layout that fits the screen: one column on iPhone; list and detail side by side (`NavigationSplitView`) on iPad and on an unfolded iPhone Duo (foldable). The iPhone Duo was checked in the simulator folded (portrait and landscape), unfolded, and rotated while unfolded ([record](docs/evidence/screenshots/ios-issue-119/README.md), Japanese)

## Setup

1. Create two APIs in microCMS (list format). Create **`categories` first** (`announcements` refers to `categories`). In "Create API" (「APIの作成」), set the endpoint and type. On the "Define API schema" screen (「APIスキーマを定義」), use "Import from a file" (「ファイルインポートする場合はこちらから」) to load `schemas/categories.json`, then `schemas/announcements.json`. (Checked on a new, empty service on 2026-11-20. Record: `docs/evidence/microcms/20261120-empty-service-import.md`.) The fields are described in the tables below
2. (Optional) Load the sample data. In each API's content list, use "Import" (「インポートする」) to load `samples/categories.csv`, and **after it finishes**, `samples/announcements.csv` (starting while `categories` is still importing fails). The import screen lets you choose the status after import, draft or published: **choose published** (drafts are not returned by the API and do not appear in the app). Of the 10 announcements, the outage notice (「障害発生のお知らせ」) is pinned
3. Create an API key with GET permission only
4. Create the config file

   ```bash
   cp ios/Config/Secrets.example.xcconfig ios/Config/Secrets.xcconfig
   # Set MICROCMS_SERVICE_DOMAIN and MICROCMS_API_KEY (this file is ignored by git)
   ```

5. Build and test

   ```bash
   xcodebuild -project ios/ServiceAnnouncement.xcodeproj -scheme ServiceAnnouncement \
     -destination 'platform=iOS Simulator,name=iPhone 17' CODE_SIGNING_ALLOWED=NO test
   ```

The API key is embedded in the app and can be extracted. **Always use a key with GET permission only.**

### Android version

Open `android/` in Android Studio, or run it with the commands below (requires JDK 17+ and the Android SDK).

```bash
cp android/secrets.example.properties android/secrets.properties
# Set MICROCMS_SERVICE_DOMAIN and MICROCMS_API_KEY (ignored by git; the same GET-only key as iOS)
cd android && ./gradlew testDebugUnitTest installDebug
```

| Item | Details |
|---|---|
| UI | Jetpack Compose, Material 3 (dynamic color on Android 12+), dark theme. On wide screens (tablets, unfolded foldables, landscape) the list and detail are shown side by side (Material 3 adaptive) |
| Architecture | Follows the official Guide to app architecture: a UI layer (ViewModel + StateFlow) and a data layer (Repository) |
| Networking | Ktor Client + ContentNegotiation (kotlinx.serialization) |
| Features | Same as iOS (list, detail, filter, pagination; colors, order and visibility; Japanese, English and Spanish; pinning; pull-to-refresh and refetch on returning to the foreground) |

## Claude Code and the microCMS MCP server (optional)

The repository's `.mcp.json` contains no keys; it reads environment variables. Define them before starting Claude Code.

```bash
export MICROCMS_SERVICE_ID=xxxx          # xxxx in https://xxxx.microcms.io
export MICROCMS_MCP_API_KEY=xxxxxxxx     # The AI key (separate from the app key)
```

| Key | Permissions |
|---|---|
| App | GET on the content API only (it is embedded in the app and can be extracted) |
| AI | GET on the content API, and "Get API information" on the management API. Add PATCH only while the AI writes translations as drafts, and remove it afterwards |

- `.claude/settings.json` limits which microCMS MCP tools the AI can use. Allowed: 6 read tools and the draft-only write tool `microcms_update_content_draft_only`. Denied: the other 12 write tools and 2 tools that read member information (denied tools are hidden from the AI).
- Claude Code settings can only stop MCP tools. While the AI key has PATCH, `curl` and the like from Bash could change published content. That is why PATCH is added only while working. The Hobby plan allows only 2 API keys, so a separate write key is not possible.

The Skills in `.claude/skills/` are available when you open the repository in Claude Code. They are written in Japanese, and you can ask in Japanese or English.

| Skill | Example request | Writes to microCMS |
|---|---|---|
| `microcms-schema-inspect` | "Check whether the schema and the app's models match" | No |
| `microcms-swift-model-sync` | "Add the new field to the Swift models" | No |
| `microcms-query-check` | "Check whether these filters and orders are correct" | No |
| `category-color-contrast` | "Are any category colors hard to read text on?" | No |
| `microcms-l10n-audit` | "Count the missing Spanish translations" | No |
| `microcms-translate-draft` | "Find the missing Spanish translations and add them as drafts" | Writes empty translation fields as **drafts**. A human publishes them in the admin UI |

## Adding a language

Spanish was added with these steps.

1. In the admin UI, add `title<Xx>` (text) and `description<Xx>` (text area) to `announcements`, and `name<Xx>` (text) to `categories`, all optional. Export the schemas and replace the files in `schemas/`. Add an empty column at the same position to the CSV files in `samples/` too (the import fails when the column count does not match the schema)
2. Add the language to the apps
   - iOS: add a case to `ContentLanguage` in `Entity/News.swift`, a parameter to `localized`, and a branch to `Locale.contentLanguage`. Add the fields to each model. Create `<xx>.lproj/Localizable.strings`, and register it in the project and add it to `knownRegions` with the xcodeproj gem
   - Android: `ContentLanguage`, `of` and `localized` in `data/Models.kt`, and the fields in each model. Create `res/values-<xx>/strings.xml` (`generateLocaleConfig` adds it to the per-app language settings automatically)
   - Decide in `localized` which language to show when a field is empty (Spanish falls back to English, then Japanese)
3. Add the translations. Ask Claude Code to "find the missing <language> translations and add them as drafts", then check the drafts in the admin UI and publish them. Record: `docs/evidence/translate-draft-20261120/`

## microCMS schema

### `categories` (list format)

| Field ID | Type | Required | Description |
|---|---|---|---|
| `nameJa` | Text | ✓ | Category name |
| `nameEn` | Text | | English name (empty: Japanese) |
| `nameEs` | Text | | Spanish name (empty: English, then Japanese) |
| `color` | Text | | `#RRGGBB`. A validation regex `^#[0-9A-Fa-f]{6}$` is recommended (the admin UI then rejects invalid values). Unset or invalid: blue (system blue) |
| `sortOrder` | Number | | Sorted in ascending order |
| `isVisible` | Boolean | | Only categories set to `true` are shown. Unset: hidden |

### `announcements` (list format)

| Field ID | Type | Required | Description |
|---|---|---|---|
| `titleJa` | Text | ✓ | Title |
| `descriptionJa` | Text area | ✓ | Body |
| `titleEn` | Text | | English title (empty: Japanese) |
| `descriptionEn` | Text area | | English body (empty: Japanese) |
| `titleEs` | Text | | Spanish title (empty: English, then Japanese) |
| `descriptionEs` | Text area | | Spanish body (empty: English, then Japanese) |
| `category` | Content reference (`categories`) | ✓ | Announcements not in a visible category are not listed |
| `isPinned` | Boolean | | When on, the announcement is pinned to the top of the list with a pin icon |

Categories are not identified by their content ID strings. Auto-generated IDs are fine.

## Layout

| Path | Contents |
|---|---|
| `ios/ServiceAnnouncement/Model.swift` | Fetching, pagination, filtering, state (`@MainActor @Observable`) |
| `ios/ServiceAnnouncement/Entity/` | `Announcement`, `Category`, `ResponseContainer` (Codable) |
| `ios/ServiceAnnouncement/Defines.swift` | Config lookup, date decoder |
| `ios/ServiceAnnouncementTests/` | Decoding, colors and contrast, visibility rules, localization, fetching, pagination and filtering (stubbed network) |
| `android/app/src/main/java/.../data/` | Models (kotlinx.serialization), fetching (Ktor), list display rules |
| `android/app/src/main/java/.../ui/` | ViewModel, Compose screens, M3 theme |
| `android/app/src/test/` | Decoding, colors and contrast, visibility rules, pagination (Ktor MockEngine) |
| `schemas/`, `samples/` | microCMS schemas and sample data shared by iOS and Android |
| `.claude/skills/` | Agent Skills for Claude Code (schema diff, Swift model sync, query check, contrast, translation audit, translation drafts) |
| `docs/` | Development records (experiments, decisions, evidence) |

## Development records

This repository was reworked with Claude Code, the microCMS MCP server and Agent Skills for an article in the Qiita Advent Calendar 2026 (microCMS). The records in `docs/` are in Japanese.

- A/B comparison with and without MCP and Skills: `docs/experiments/results.md`
- Proof that CMS changes reach the app (8 scenarios, 0 rebuilds): `docs/evidence/demo-d/README.md`
- AI proposals and human decisions: `docs/decisions/`

"PR #NN" and "Issue #NN" in `docs/` are numbers in the private repository used for development. They cannot be linked from this repository.
The public version leaves out the working notes for the AI (`CLAUDE.md`) and the raw logs of the A/B runs (`docs/experiments/runs/*/session.jsonl`). It includes each run's summary (`run.md`, `result.md`, diff, test results) and the scores.

## License

MIT (`LICENSE.txt`), including the original template's copyright notice. `.claude/skills/microcms-docs` and `microcms-guide` are bundled from [microcmsio/skills](https://github.com/microcmsio/skills) (`.claude/skills/LICENSE-microcmsio-skills.txt`).
