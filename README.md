# TV Box Native

Native SwiftUI iOS 27 app for TV Box, on the same Supabase backend as the web app. Engineering rules live in `.claude/skills/tv-box-native-development/SKILL.md` and the roadmap in `docs/IMPLEMENTATION_PLAN.md`. The first rule: iOS native first, parity with the web app second.

## Layout

| Path | Contents |
|---|---|
| `tv-box-native/` | App target: app wiring, feature views, assets |
| `Packages/TVBoxKit/Sources/` | Modules: `TVBoxCore`, `TVBoxDesignSystem`, `TVBoxData`, `TVBoxAuth`, `TVBoxOnboarding`, `TVBoxShell`, `TVBoxHome`, `TVBoxShowDetail`, `TVBoxSearch`, `TVBoxActivity`, `TVBoxSocial`, `TVBoxProfile`, `TVBoxRecap`, `TVBoxNotifications`, `TVBoxIntents`, `TVBoxTestSupport` |
| `Packages/TVBoxKit/Tests/` | A test target for every module except `TVBoxDesignSystem` and `TVBoxTestSupport`; the design system is exercised through previews and the UI tests |
| `tv-box-nativeUITests/` | UI tests, one file per screen |
| `supabase/` | Migrations, Edge Functions, and their tests |
| `project.yml` | XcodeGen spec; generates `tv-box-native.xcodeproj` |
| `scripts/` | `verify.sh` (build, lint, test) and `watch.sh` (runs verify steps on request) |

## Setup

1. Copy `tv-box-native/Core/Secrets.example.swift.txt` to `tv-box-native/Core/Secrets.swift` and fill in the keys.
2. `./scripts/verify.sh setup` installs SwiftLint, XcodeGen, Periphery, and xcbeautify with Homebrew. On a new Mac, also run `sudo DevToolsSecurity -enable` once, or the first UI test run stops behind a hidden password prompt.
3. `./scripts/verify.sh generate` creates the Xcode project.

## Everyday commands

`./scripts/verify.sh [lint|package|coverage|build|ui|uicoverage|timings|seed|screens|perf|archive|upload|backend|deadcode|all]`. `screens` tours every screen on the smallest and largest iPhones in light, dark, and Increased Contrast, at the default and the largest text sizes, keeping each screen's screenshot, accessibility tree, and audit findings in `.verify/screens`; `perf` times the launch and scrolling; `archive` and `upload` make and send a TestFlight build (see `docs/DEVICE_CHECKLIST.md`). Package tests run without a simulator in seconds; UI tests run at once on a pool of clones of the iPhone simulator named by `SIMULATOR_NAME` ("… UI 1", "… UI 2", and so on), which `scripts/simulator-pool.py` keeps booted between runs, because a freshly booted simulator slows every test for minutes: one simulator per performance core and per 3 GB of memory, whichever is fewer, at most 8 (set `UI_WORKERS` to choose). Each simulator runs its share straight from the build's `.xctestrun` with `xcodebuild test-without-building`, so `build` must run first; `scripts/ui-shard.py` deals out single tests, not whole classes, balancing the shares by each test's last time, from `scripts/ui-test-seconds.json` and the last runs on this Mac (`seed` copies this Mac's times into that file), and the shares' result bundles are merged into one. A test still running after 2 minutes fails rather than holding up the run, and a failed test runs once more, since the simulator's accessibility audit now and then never returns. The whole suite of over 200 tests takes about 9 minutes on six simulators with the pool warm; `timings` lists the slowest tests and the steps inside them. To run only some tests, list classes or single tests (`tv-box-nativeUITests/HomeUITests/testName`) one per line in `.verify/only-testing`. `uicoverage` merges the shares' coverage profiles with `llvm-profdata` and lists every app line no UI test reached. `UI_SHARD=2/5` runs the second of five even shares of the tests, which is how CI splits the suite over five machines after one build. `deadcode` reads the index the build writes, so it doesn't build the app again. `coverage` runs the package tests itself, so it can be used on its own. Build output goes to `~/Library/Caches/tv-box-native` (override with `BUILD_DIR`), because synced folders such as `~/Documents` break code signing.

## Backend tests

`./scripts/verify.sh backend` starts the local Supabase stack, runs every SQL test in `supabase/tests`, then runs the Edge Function tests in `supabase/functions/tests` with coverage (it needs Docker, the Supabase CLI, Deno, and `psql`, which it also finds in Homebrew's `libpq`); the `backend` CI job runs the same command. The tests call each function's handler in-process through `tests/invoke.ts` so coverage counts the function code, and one test also calls every function through `supabase functions serve` to prove each boots in the Edge Runtime. The run fails below the line coverage in `scripts/coverage-minimums.env`.
