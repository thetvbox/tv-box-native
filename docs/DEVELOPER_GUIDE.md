# Developer guide

How TV Box Native is put together and how to change it safely. Set up first with the quick start in [`README.md`](../README.md). The full rule book is [`.claude/skills/tv-box-native-development/SKILL.md`](../.claude/skills/tv-box-native-development/SKILL.md); this guide is the short version.

## What makes this app different

- **iOS native first.** The web app ([thetvbox.github.io](https://github.com/thetvbox/thetvbox.github.io)) decides *what* the app does, never *how*. Use the system's own UI (sheets, menus, pickers, `TabView`, `NavigationStack`, `.searchable`) and Liquid Glass before drawing anything custom.
- **Light and dark, always.** Every screen is checked in both, at the largest text size, and with VoiceOver labels.
- **iOS 18 and later.** iOS 26 and 27 get Liquid Glass; iOS 18 gets its standard styles. Reach newer features only through the helpers in `TVBoxDesignSystem/Adaptive` (a lint rule checks), and give anything else newer than iOS 18 an `if #available` fallback.
- **Tested end to end.** Every change ships package tests, UI tests, and keeps the coverage gates green.

## Where things live

| You want to change | Look in |
|---|---|
| A screen's layout | `tv-box-native/Features/<Feature>/Views/` |
| A screen's logic, model, or data loading | `Packages/TVBoxKit/Sources/TVBox<Feature>/` (`Models/`, `Backend/`, and folders of its own) |
| Shared colors, type, spacing, glass, icons | `Packages/TVBoxKit/Sources/TVBoxDesignSystem/` |
| Supabase, TMDB, Trakt, TVmaze calls and caching | `Packages/TVBoxKit/Sources/TVBoxData/` |
| Numbers, symbols, IDs, URLs | `<Module>Constants.swift` in that module, or `<Feature>ViewConstants.swift` in the app |
| Accessibility identifiers and launch switches for UI tests | `Shared/` |
| How the app starts (live or sample data) | `tv-box-native/App/AppEnvironment.swift`, `TVBoxCore/LaunchMode.swift` |
| Sample data for previews and UI tests | `tv-box-native/App/Offline/` |
| Widgets, notification extension | `TVBoxWidgets/`, `TVBoxNotificationService/` |
| Database and server functions | `supabase/migrations/`, `supabase/functions/` |

The app target only wires things together and holds the feature views. Logic lives in the `TVBoxKit` package, one module per feature, so it can be tested in seconds without a simulator. Modules only reach each other through `public` types, and `TVBoxCore` never imports a feature.

## How data flows

`AppEnvironment` builds every service once at launch. On a normal launch it uses the live Supabase backends. With `-uitest`, it swaps in offline backends that read `OfflineCatalog.json` and the seed files, so screens, previews, and UI tests all run without the network. Feature models are `@Observable`, receive their backend as a protocol through the initializer, and update the screen right away (optimistic UI), rolling back with an error if the save fails.

## House rules you'll hit first

- **No magic numbers or strings.** Every number, SF Symbol name, identifier, and URL goes in the module's constants file. User-facing text stays in the view and is picked up by the String Catalog.
- **One-line comments only.** Say what the next line does. Two `//` lines in a row fail lint.
- **Every view has a `#Preview`.**
- **No force unwraps, `try!`, or `fatalError`** outside tests; no singletons, no Combine, no `DispatchQueue` where `async`/`await` works.
- **Lines up to 140 characters**, zero SwiftLint and compiler warnings (`swiftlint lint --strict`).
- **No dead code.** Periphery (`./scripts/verify.sh deadcode`) fails the build on anything unused.

## Adding or changing a screen

1. Put the logic in the feature's package module, with tests in `Packages/TVBoxKit/Tests/<Module>Tests` (Swift Testing). Cover the failure path, not just the happy one.
2. Build the view in `tv-box-native/Features/<Feature>/Views/` from system components and the design system, with a `#Preview` in light and dark.
3. Give every control an accessibility label and an identifier from `Shared/AccessibilityID*.swift`.
4. Add or update the UI test in `tv-box-nativeUITests/<Screen>UITests.swift`, launched with the right `-uitest-scenario`. Use `-uitest-fail <call>` or `-uitest-slow <call>` to reach error and loading states.
5. Add the screen to `ScreenTourUITests` and look at its screenshots from `./scripts/verify.sh screens`.
6. Record any decision in one line in `docs/IMPLEMENTATION_PLAN.md`.

## Testing

| Command | What it does | Time |
|---|---|---|
| `./scripts/verify.sh lint` | SwiftLint, strict | seconds |
| `./scripts/verify.sh coverage` | Package tests with the coverage gate | about a minute |
| `./scripts/verify.sh build` | Builds the app and its UI tests | a few minutes, seconds when little changed |
| `./scripts/verify.sh ui` | Every UI test once, spread over iOS 18, 26, and 27 (needs `build` first) | about 10 minutes |
| `./scripts/verify.sh uiall` | Every UI test on all three systems, before a release | about half an hour |
| `./scripts/verify.sh uicoverage` | After `uiall`, lists every app line no UI test reached | a minute |
| `./scripts/verify.sh runtimes` | Installs any missing iOS simulator | once |
| `./scripts/verify.sh screens` | Screenshots every screen in light and dark | a few minutes |
| `./scripts/verify.sh deadcode` | Builds and runs Periphery | a few minutes |
| `./scripts/verify.sh backend` | Database and Edge Function tests (Docker, Supabase CLI, Deno, `psql`) | a few minutes |
| `./scripts/verify.sh all` | `lint`, `coverage`, `build`, the dead-code scan, `ui`, and `backend` | about 20 minutes |

To run only some UI tests, list classes or tests one per line in `.verify/only-testing`, for example `tv-box-nativeUITests/HomeUITests`; those run on all three systems. Run only the ones your change touches. CI runs lint, package tests, dead code, and the backend tests on your pull request; the owner runs the full UI suite before a release. The gates are in `scripts/coverage-minimums.env`: the package at 99.75%, the app at 100% under the UI tests, and the Edge Functions at 100%.

UI tests sit one file per screen, with their helpers in `Support/`, the screenshots in `Tour/`, and the timings in `Performance/`.

### How the UI test runner works

`scripts/simulators.py` keeps a few simulators of each system booted between runs, as many as this Mac's memory and cores allow (a number in `.verify/ui-workers` overrides it). `scripts/ui-shard.py` deals the tests out by how long each took last time (`scripts/ui-test-seconds.json`; `seed` refreshes it), and gives each test to one system, a different one every day, so three days cover everything. Each simulator runs its share from the last `build`. A test still running after 2 minutes fails (`UI_TEST_ALLOWANCE`, in seconds), and a failed test runs once more. `timings` lists the slowest tests. Build output goes to `~/Library/Caches/tv-box-native` (`BUILD_DIR` overrides), because synced folders such as `~/Documents` break code signing.

`backend` starts the local Supabase stack, runs the SQL tests in `supabase/tests`, then the Edge Function tests in `supabase/functions/tests` with coverage.

`supabase/queries` holds read-only questions for the live database, such as how far new sign-ins get. They return counts, never names.

## Backend changes

There is one Supabase project, shared with the web app and real people. Changes must be additive (the web app has to keep working), and every migration ships with a test in `supabase/tests`. Only the owner applies migrations and deploys Edge Functions, after your pull request is merged.

The website's repository also defines parts of this database: `season_splits`, `record_season_splits`, `send-push`, and `report-bug` live only there, so they don't exist on the local stack. Both repositories change `notify_on_show_finished`; compare with production before redefining it.

## Releases

Only the owner archives and uploads TestFlight builds (`./scripts/verify.sh upload`, which archives the code as it is first). Builds are numbered by the time they're made, and the version is `MARKETING_VERSION` in `project.yml`.
