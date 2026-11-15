# TV Box Native

Native SwiftUI iOS 27 app for TV Box, on the same Supabase backend as the web app. Engineering rules live in `.claude/skills/tv-box-native-development/SKILL.md` and the roadmap in `docs/IMPLEMENTATION_PLAN.md`. The first rule: iOS native first, parity with the web app second.

## Layout

| Path | Contents |
|---|---|
| `tv-box-native/` | App target: app wiring, feature views, assets |
| `Packages/TVBoxKit/Sources/` | Modules: `TVBoxCore`, `TVBoxDesignSystem`, `TVBoxData`, `TVBoxOnboarding`, `TVBoxAuth`, `TVBoxShell`, `TVBoxNotifications`, `TVBoxTestSupport` |
| `Packages/TVBoxKit/Tests/` | A test target for every module except `TVBoxDesignSystem`, which is exercised through previews and the UI tests |
| `tv-box-nativeUITests/` | UI tests, one file per screen |
| `supabase/` | Migrations, Edge Functions, and their tests |
| `project.yml` | XcodeGen spec; generates `tv-box-native.xcodeproj` |
| `scripts/` | `verify.sh` (build, lint, test) and `watch.sh` (runs verify steps on request) |

## Setup

1. Copy `tv-box-native/Core/Secrets.example.swift.txt` to `tv-box-native/Core/Secrets.swift` and fill in the keys.
2. `./scripts/verify.sh setup` installs SwiftLint, XcodeGen, Periphery, and xcbeautify with Homebrew. On a new Mac, also run `sudo DevToolsSecurity -enable` once, or the first UI test run stops behind a hidden password prompt.
3. `./scripts/verify.sh generate` creates the Xcode project.

## Everyday commands

`./scripts/verify.sh [lint|package|coverage|build|ui|timings|backend|deadcode|all]`. Package tests run without a simulator in seconds; UI tests run on several clones of the iPhone simulator named by `SIMULATOR_NAME` at once: one per two performance cores and per 4 GB of memory, at most 8 (set `UI_WORKERS` to choose; more than that made the simulators crash and audits misread screens on a 6-core Mac). Xcode gives each clone whole test classes, so keep each class to a handful of tests. A test still running after 5 minutes fails rather than hanging the run. The whole suite of 145 tests takes about 12 minutes on a 6-core Mac and about a fifth of that per CI machine; `timings` lists the slowest tests and the steps inside them. `UI_SHARD=2/5` runs the second of five even shares of the test classes, which is how CI splits the suite over five machines after one build. `deadcode` reads the index the build writes, so it doesn't build the app again. `coverage` runs the package tests itself, so it can be used on its own. Build output goes to `~/Library/Caches/tv-box-native` (override with `BUILD_DIR`), because synced folders such as `~/Documents` break code signing.

## Backend tests

`./scripts/verify.sh backend` starts the local Supabase stack, runs every SQL test in `supabase/tests`, then runs the Edge Function tests in `supabase/functions/tests` with coverage (it needs Docker, the Supabase CLI, Deno, and `psql`, which it also finds in Homebrew's `libpq`); the `backend` CI job runs the same command. The tests call each function's handler in-process through `tests/invoke.ts` so coverage counts the function code, and one test also calls every function through `supabase functions serve` to prove each boots in the Edge Runtime. The run fails below the line coverage in `scripts/coverage-minimums.env`.
