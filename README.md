# RemoteRecruit

A production-quality iOS app for browsing remote job listings, built with SwiftUI and a strict MVVM architecture. Jobs are sourced live from the free, public [Remotive API](https://remotive.com/api/remote-jobs).

| Aspect | Detail |
| --- | --- |
| **Language** | Swift 5.9+ |
| **UI** | SwiftUI |
| **Minimum iOS** | 16.0 |
| **Architecture** | MVVM + dependency injection |
| **Dependencies** | None — Apple frameworks only |
| **Tested with** | Xcode 16+ (verified on Xcode 26.4) |

---

## 1. Setup & Running

```bash
git clone <your-repo-url>
cd "Remote Recruit"
open RemoteRecruit.xcodeproj
```

1. Open `RemoteRecruit.xcodeproj` in Xcode.
2. Select the **RemoteRecruit** scheme and an iOS Simulator (e.g. *iPhone 17*) or a connected device.
3. Press **⌘R** to build and run.

The project uses Xcode's modern *file-system–synchronized groups*, so any file you add inside the `RemoteRecruit/` or `RemoteRecruitTests/` folders is picked up automatically — there is no manual "Add to target" step.

### Running from the command line

```bash
# Build
xcodebuild build -project RemoteRecruit.xcodeproj -scheme RemoteRecruit \
  -destination 'platform=iOS Simulator,name=iPhone 17'

# Test
xcodebuild test -project RemoteRecruit.xcodeproj -scheme RemoteRecruit \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

---

## 2. Architecture

The app follows a strict **MVVM** layering. The dependency arrows only ever point downward, and **Views never reference networking** — they talk only to their ViewModel.

```text
┌──────────────┐     observes      ┌──────────────────┐     calls       ┌────────────────────┐
│    Views     │ ───────────────▶  │    ViewModels    │ ─────────────▶  │  Services (proto)  │
│  (SwiftUI)   │   @Published      │  (@MainActor)    │  async/await    │  JobServiceProtocol│
└──────────────┘                   └──────────────────┘                 └────────────────────┘
                                            ▲                                     │
                                            │ constructor injection               │ implemented by
                                   ┌────────┴─────────┐               ┌───────────┴───────────┐
                                   │  AppEnvironment  │               │ RemotiveJobService     │
                                   │ (service locator)│               │ MockJobService         │
                                   └──────────────────┘               └────────────────────────┘
```

### Layers

- **Models (`Models/`)** — `Job` is a pure value type. It is `Codable` and decodes directly from the Remotive payload via `CodingKeys` (snake_case → camelCase) using a resilient `init(from:)` that tolerates missing/`null` fields. Display logic lives in computed properties (`salaryDisplay`, `locationDisplay`, `plainDescription`).
- **Services (`Services/`)** — all I/O lives behind protocols:
  - `JobServiceProtocol` — the seam the ViewModels depend on.
  - `RemotiveJobService` — live implementation using a small, generic `NetworkClient`.
  - `MockJobService` — in-memory data (12 entries) with a simulated 200 ms delay; used by Previews and tests.
  - `NetworkClient` — a thin, injectable `URLSession` wrapper that maps transport/HTTP/decoding failures into a typed `NetworkError`.
  - `PersistenceService` / `UserDefaultsPersistence` — saved-job bookmarking.
- **ViewModels (`ViewModels/`)** — `@MainActor` `ObservableObject`s that own UI state via `@Published`, drive a `ViewState` enum (`idle / loading / loaded / empty / error`), and receive services through their initializer.
- **Views (`Views/`)** — declarative SwiftUI that renders ViewModel state. Reusable pieces live in `Views/Components/`.

### Dependency Injection

- **`AppEnvironment`** is a lightweight service locator (`struct`) exposing `.live` (real network) and `.mock` (in-memory) configurations.
- It is injected into the SwiftUI environment at the app root (`\.appEnvironment`).
- **No ViewModel ever reads a singleton.** The root view and `navigationDestination` read the environment and pass the concrete service into each ViewModel's `init` (**constructor injection**). This makes every ViewModel trivially testable with a mock.
- **Previews always use `AppEnvironment.mock`**, and the environment key even defaults to `.mock`, so no preview can accidentally hit the network.

### Async patterns

- All asynchronous work uses **`async`/`await`** — there are no completion-handler callbacks.
- Network calls use `URLSession.data(for:)`.
- **Combine is used only where it adds clarity**: the search field debounce. `$searchText` is debounced (400 ms), de-duplicated, and `dropFirst()`-ed (the initial empty value is already loaded in `init`) before triggering a reload.
- In-flight requests are cancelled when a newer search supersedes them (`Task` cancellation), and `CancellationError` is swallowed so a cancelled request never overwrites fresh UI state.

---

## 3. Data Source

- **API:** `GET https://remotive.com/api/remote-jobs?search={query}` returning `{ "jobs": [ … ] }`.
- **Why Remotive?** It's free, requires no authentication or API key, returns rich fields (salary, tags, company logo, HTML description), and is well suited to a search + detail UX.
- **Rate-limit considerations:** Remotive asks consumers to be gentle with the unauthenticated endpoint. To respect that:
  - Searches are **debounced (400 ms)** so typing doesn't fire a request per keystroke.
  - An empty search uses `limit=20` rather than pulling the entire catalogue.
  - Client-side filtering (`filteredJobs`) gives **instant feedback** while a network request is still in flight, reducing the perceived need to spam requests.
  - There is no single-job endpoint, so detail fetches reuse the list response and select by `id`.

---

## 4. Assumptions

- **HTML stripping.** Descriptions arrive as raw HTML. `HTMLConverter` parses them with `NSAttributedString`'s `.html` document type (the approach required by the spec). Because that API is main-thread-only, `plainDescription` uses it when on the main thread and falls back to a fast, thread-safe regex strip otherwise (e.g. in background tests). The detail screen renders the HTML as an `AttributedString` (with foreground color cleared so it adapts to light/dark mode).
- **Salary fallback.** The API returns `null`/empty salaries frequently. These decode to `""` and display as **"Not specified"**; the salary badge is hidden entirely in the list row when not specified.
- **Location fallback.** Empty `candidate_required_location` displays as **"Remote"**.
- **Detail-fetch strategy.** The list payload already contains full descriptions, so navigation passes the `Job` directly for an instant detail screen. `loadDetailIfNeeded()` re-fetches only when the description looks truncated (< 200 chars), keeping the UI responsive without a guaranteed extra round-trip.
- **Saved jobs scope.** Bookmarks are **local only**, stored as a `Set<Int>` of job IDs in `UserDefaults` under `saved_job_ids`. There is no remote sync or account system.
- **Categories.** Each job carries a canonical Remotive `category` field (e.g. `"Software Development"`, `"Design"`, `"Sales"`). The filter maps the spec's fixed labels onto those category names client-side — `Engineering` → Software Development / DevOps / Data / AI, `Customer Support` → Customer Service, etc. — with an `Other` bucket for anything unmatched. (Earlier the filter guessed from the free-form `tags` array, which is unreliable; matching on `category` is correct.)
- **Description formatting.** Remotive descriptions mix HTML with Markdown emphasis (`**bold**`). Since `NSAttributedString`'s HTML parser ignores Markdown, `HTMLConverter` first converts paired `**…**` to `<strong>…</strong>` (and drops stray markers) so the text renders cleanly with no literal asterisks. The parsed `AttributedString` is built once and cached in `JobDetailViewModel` rather than recomputed on every view render.

---

## 5. Testing

Tests live in `RemoteRecruitTests/` and run with **⌘U** (or the `xcodebuild test` command above). All 13 tests pass.

### What's covered

- **`JobListViewModelTests`** (uses `MockJobService`)
  - `test_initialLoad_setsLoadedState` — successful load → `.loaded`.
  - `test_searchDebounce_filtersCorrectly` — client-side title/company filtering.
  - `test_emptyResults_setsEmptyState` — no results → `.empty`.
  - `test_networkError_setsErrorState` — thrown error → `.error`.
  - `test_refresh_clearsAndReloads` — refresh clears and reloads.
  - `test_categoryFilter_filtersJobs` — category selection narrows results.
- **`JobDetailViewModelTests`** (isolated `UserDefaults` suite per test)
  - `test_toggleSave_persists` / `test_toggleSave_unpersists` — bookmark persistence.
  - `test_openURL_callsOpenerWithCorrectURL` — URL opening via an injected opener (no Safari launch).
  - `test_savedState_reflectsExistingPersistence` — initial saved state hydration.
- **`NetworkClientTests`** (uses `MockURLProtocol`)
  - `test_fetchJobs_decodesValidResponse` — JSON → `RemotiveResponse` decoding.
  - `test_fetchJobs_throwsOnHTTPError` — 500 → `NetworkError.httpError(500)`.
  - `test_fetchJobs_throwsDecodingErrorOnMalformedJSON` — bad JSON → `NetworkError.decodingError`.

### Approach & coverage

- **ViewModel tests** inject `MockJobService` (configurable for empty/error/delay), so they're deterministic and never touch the network.
- **NetworkClient tests** stub the transport layer with a `URLProtocol` subclass (`MockURLProtocol`), exercising the real decoding/HTTP-status logic against canned responses.
- The seams (`JobServiceProtocol`, injectable `URLSession`, injectable `PersistenceService`, injectable `urlOpener`) mean the ViewModel and service logic — the spec's coverage target (≥ 70%) — are fully testable without UI or network.
- To view a coverage report: **Product ▸ Scheme ▸ Edit Scheme ▸ Test ▸ Options ▸ Gather coverage**, then run **⌘U** and open the **Report navigator ▸ Coverage** tab.
