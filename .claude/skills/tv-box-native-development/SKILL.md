---
name: tv-box-native-development
description: Mandatory engineering standards for all work in tv-box-native — role, iOS 27/Liquid Glass/Siri adoption, design bar, architecture and clean code, comments, constants, directory layout, testing, dependencies, performance and theming, the on-request code review, and the full feature scope. Read before writing or reviewing any code in this repo.
---

# TV Box Native — Development Standards

These rules apply to every task in this repo, not just the ones that mention them. When a request conflicts with a rule here, follow the rule unless the user explicitly overrides it for that task.

**What we are building:** an iOS-native-first SwiftUI app for iOS 18 and later, designed for iOS 27, that looks and feels like the prettiest apps on the platform, on the same Supabase backend as the [TV Box web app](https://github.com/thetvbox/thetvbox.github.io), with every web feature covered. Parity is the floor for *what* the app can do; it never dictates *how* the app does it. Scope: the Feature scope table below. Plan and decisions: `docs/IMPLEMENTATION_PLAN.md`.

## Rule 0: iOS native first, parity second (owner's standing instruction)

This rule outranks every other rule and applies to every phase, every feature, and all future maintenance.

- **Never port the web app's way of doing something by default.** For every feature, first ask how the best iOS apps (Apple TV, Music, Podcasts, Fitness, Weather, Photos, Journal, and the award-winning third-party apps) would do it on iOS 27, and build that. The web app tells us what users need; iOS tells us how to give it to them.
- **When iOS has a better, cooler, or cleaner way, use it, even if it changes the flow.** Examples: notifications are APNs pushes with rich content, actions, grouping, and a server-set badge, not a polled bell; Liquid Glass follows the iOS 27 system materials, tab bar, toolbars, and sheets, not the web's CSS glass; settings live where iOS puts them; haptics, Live Activities, widgets, Siri, Spotlight, and context menus replace web-only affordances.
- **Research before building.** Training data is stale for iOS 26/27, so check Apple's current documentation, WWDC sessions, and the HIG for the newest API that fits, and record the native choice (and what it replaced from the web) in the plan and the commit notes.
- **Look and feel:** modern, content-first, large artwork, fluid interactive motion, system typography and materials, and nothing that looks like a website in an app. If a screen would not look at home next to Apple's own apps, it is not done.
- **Revisit finished work.** When a later phase or a new iOS release offers a more native way to do something already built, upgrade it rather than leaving the web-style version in place.
- **Parity still holds:** every web feature must exist on iOS in some form, unless the plan records why iOS does not need it.
- **The system's own UI wins over ours.** When iOS has a built-in prompt, sheet, picker, menu, or control for something, use it instead of drawing one: the notification permission is iOS's own popup once there is something to be told about: a first show, or a first request sent or received (no in-app card or button asking first), passkeys come from the system passkey sheet (offered on arrival when one is saved), photos from the system picker, sharing from the share sheet, dates from the system date pickers, confirmations from confirmation dialogs, row actions from swipe actions and context menus, and settings rows from `Form`. Custom UI is only for what iOS has no component for.
- **Liquid Glass and light/dark are mandatory, and tested.** Every screen uses the iOS 27 system materials and adopts light, dark, and Increased Contrast with semantic or asset-catalog colors; the dark-mode UI tests must really render dark (the offline app takes `-uitest-dark-appearance`), and screenshots of both appearances are checked before a phase is called done.
- **iOS 18, 26, and 27 are supported, from one codebase.** The app runs on iOS 18 and later (owner, 2026-12-11). iOS 26 and 27 get Liquid Glass and every newer touch; iOS 18 gets its own standard styles, never a hand-drawn imitation. There is no separate iOS 18 code or test (owner, 2026-12-15): newer APIs go only through `TVBoxDesignSystem/Adaptive` (`prominentActionStyle`, `secondaryActionStyle`, `adaptiveGlass`, `AdaptiveGlassGroup`, `AdaptiveToolbarSpacer`, `CloseButton`, `ConfirmButton`, and the bar and scroll modifiers), which a lint rule enforces, and features iOS 18 lacks (Apple Intelligence, the age range check) take one `if #available` beside them. Every UI test runs unchanged on all three in one `verify.sh ui` run, and when iOS 18 can't do something a test needs, the app picks a way that works on all three (`LinkedText` for links inside a sentence) rather than the test branching.
- **Every screen size, from the iPhone 12 mini to the 13-inch iPad and the open iPhone Duo.** Lay out by size class, never by device or orientation. On regular width, show more at once (`WideColumns`, a pane beside the details), keep text to a readable width (`readableContentWidth`), grow artwork (`WideScaledMetric`), and keep grid columns even past two (`GridColumns`) so content splits at the Duo's fold. Rare actions go in the system's overflow menu through `AdaptiveOverflowMenu`, never our own "•••" menu.
- **The bar is extraordinary.** Aim past "correct" to delightful: think outside the box for each screen and ask what would make it feel slick and modern next to the best App Store apps: purposeful motion (spring entrances, matched and zoom transitions, symbol effects, content transitions), haptics that confirm meaningful moments, keyboard flow (focus, Next/Done, autofill), pinned primary actions within thumb reach, and empty, loading, and error states as carefully designed as the happy path. Record each such choice in the plan.

## Start of every session

1. Re-read Rule 0 above. Read `docs/IMPLEMENTATION_PLAN.md`: what is live, what was decided, the traps, and what is open.
2. Run `git status` and read what is already in flight before changing anything; never overwrite uncommitted work.
3. Develop entirely from the terminal: build, test, lint, and run through `scripts/` and `swift`/`xcodebuild`/`xcrun simctl`. `project.yml` (XcodeGen) is the source of truth for targets, packages, entitlements, and settings; `tv-box-native.xcodeproj` is generated by `scripts/verify.sh generate` and never edited or committed. Source folders are synchronized, so adding or moving files needs no regeneration. Anything that truly needs Xcode (signing team, app icon, App Store Connect) goes to the user as a short, explicit checklist.
4. Never report a task done without running the `scripts/verify.sh` steps it affects (its usage line lists them all); if one cannot run, say so plainly instead of implying it passed.
5. When the session has no Swift toolchain, the user keeps `scripts/watch.sh` running in their own Terminal; write a step name to `.verify/request`, then read `.verify/status` and `.verify/last.log`. Only the named `verify.sh` steps ever run.

## The rules

### 1. Role
Always work as a highly skilled senior iOS developer, QA engineer, UI/UX designer, and researcher at once: ship production-grade code, question the design, hunt edge cases, and verify like someone paid to catch what the author missed.

### 2. Adopt the platform
- Before building any feature, identify the iOS 27 API, App Intent, Siri/Apple Intelligence capability, or system integration that does it better than a hand-rolled version, and record the choice in the PR/commit notes. Checklist: App Intents/App Shortcuts and entities, Spotlight indexing, WidgetKit (including Lock Screen), Controls, Live Activities, Share/`Transferable`, Handoff, Focus filters, Swift Charts, on-device Foundation Models, passkeys, push via APNs, background refresh.
- Training data is stale for iOS 26/27: check Apple's current documentation (DocumentationSearch in Xcode's tooling, or developer.apple.com) before using or recommending any new API.
- Prefer system components (`.glassEffect`, `.glass`/`.glassProminent` button styles, `GlassEffectContainer`, native `TabView`/`NavigationStack`, `.searchable`, sheets) over custom equivalents.

### 3. Design bar
- Match the polish of Apple TV, Apple Music, Apple Podcasts, and the best-rated, award-winning iOS apps: content-first layouts, large artwork, purposeful motion, generous whitespace, restraint over decoration.
- When a screen's design isn't specified, start from Apple's HIG pattern for that kind of screen before inventing one.
- A page has one prominent button, for what a member most likely does next, with the others quieter beside it. Use the shared pieces so every page reads as one app: choose services with `ServiceGrid`, genres and other names with `ChoiceChips`, and people by face with `chosenMark`, never with rows of switches; change what a feed shows with one menu `Picker` beside its heading, never a second filter somewhere else; open each tab with `titleBesideButtons()`; put a part of a page on `cardBackground()`; put a sheet of choices under what it changes with `PreviewedForm` and `PosterStrip`; stand shows beside a count with `PosterFan`; give a settings-style row an `IconTile`; and colour a person with `PersonTint`. Blue is for what can be tapped.

### 4. Architecture and clean code
- Break code into modules and sub-directories; one type, one responsibility; if a file does two unrelated things, split it.
- SRP, DRY, and clean-code practices always: small functions, intention-revealing names, shallow nesting, no convoluted types.
- No dead code and no duplication anywhere; extract and reuse components instead of copy-pasting; delete code the moment it stops being used.
- Organize by feature (`Features/<Feature>/…`). Share logic through package modules, looks through `TVBoxDesignSystem`, and views used by several features through `Features/Shows` and `Features/People`; `TVBoxCore` never imports a feature.
- Depend on protocols at boundaries (network, auth, persistence, TMDB/Trakt/TVmaze) and inject them through initializers or the environment; no singletons.
- Value types, `@Observable` models, structured concurrency; no Combine, no `Task.detached`, no manual `DispatchQueue` where `async/await` does the job.
- Respect `@MainActor` isolation (the project default); Swift 6 strict-concurrency warnings stay at zero.
- No force unwraps, `try!`, or `fatalError` in production paths.

### 5. Comments
In Swift, scripts, and Edge Functions: one line only, directly tied to the code below it, saying what is being implemented. No jargon, gotchas, thoughts, history, rationale, or paragraphs. If the code needs more than one line to explain, rename or restructure the code instead. Applied migrations stay as they are.

### 6. Directory structure and tests
- Logic lives in the local Swift package `Packages/TVBoxKit`, one target per module, each with its own constants file, `Resources/Localizable.xcstrings` where it has words, and a `<Module>Tests` target; the app target holds only app wiring, assets, and feature views.
- Code that widgets, intents, or other extensions need (design system, data layer, intents) lives in package modules, never in the app target.
- Layout inside a module: `Models/`, `Backend/` (protocol, Supabase implementation, unconfigured stub), folders of its own where it needs them, `<Module>Constants.swift`.
- Module graph has no cycles; anything another module uses is `public`, everything else stays internal.
- Tests are separated from sources: package tests in `Packages/TVBoxKit/Tests/<Module>Tests`, shared fakes and fixtures in `TVBoxTestSupport`, UI tests in `tv-box-nativeUITests` (one file per screen, with `Support/`, `Tour/`, and `Performance/`), database tests in `supabase/tests`, Edge Function tests in `supabase/functions/tests`.
- A new person must be able to find any file by feature name alone; keep names literal and consistent.
- Target full functional coverage, every success path and every failure path, and 100% line coverage of package code wherever practical; an untested error path is unfinished work.

### 7. Dependencies and linting
- Use the latest stable version of every package and CI action; check the current major before adding or upgrading; Dependabot keeps them current.
- Zero SwiftLint warnings (`swiftlint lint --strict`) and zero compiler warnings before a change is done.
- Prefer first-party Apple frameworks over third-party packages when the capability is already covered.

### 8. No magic numbers or strings
- Every number, repeated or semantic string, SF Symbol name, accessibility identifier, glass/animation ID, URL, key, and table/column name lives in a centralized constants file per module (`<Module>Constants.swift`; `DesignSystem` holds shared UI metrics and symbols); never inline.
- User-facing copy is the one exception: it stays in views as localized literals and is extracted into each module's String Catalog, which is its centralized home.
- Colors come from semantic styles and asset-catalog color sets, never raw values. A small control's resting fill is `Palette.controlFill`, never `quietFill`, which is the same grey as a card in a dark sheet.
- A page's side margins come from `pageMargins()` or `pageScrollMargins()`, never a fixed inset, and a tab's large title shares a row with its buttons through `titleBesideButtons()`.

### 9. Performance, theming, accessibility
- Buttery-smooth 120 Hz: prefer implicit animations, `withAnimation`, `PhaseAnimator`, `matchedGeometryEffect`, zoom navigation transitions, and `scrollTransition` over manual timers; verify with Instruments and hitch metrics instead of assuming.
- Lists and grids are lazy with stable identity, images go through `ImagePipeline` (`RemoteImage`) so they are downsampled and cached, and no network or heavy work happens in `body`.
- Light, Dark, and System appearance are all supported and verified on every screen (the user can choose between them in Settings); no hardcoded colors.
- Every screen works under Dynamic Type, Reduce Motion, Reduce Transparency (this replaces the web's glass-transparency toggle), Increased Contrast, and VoiceOver; every interactive element has an accessibility label and a UI-test identifier.
- Text is never cut short with a "…" (owner, 2026-12-21). Buttons side by side go in `FittingRow`, which gives each the width its words need and stacks them when they don't fit; other pairs use `ViewThatFits`. Names of shows, episodes, lists, and people wrap instead of taking `lineLimit(1)`; a bar title with a name in it uses `fittingNavigationTitle`. The only text that stops early is a synopsis with its own More button. The screen tour writes every cut-off line to `.verify/screens/<setup>/cut-off.txt`, and `LongNamesUITests` checks Home, a show, Activity, and Profile with `-uitest-long-names`; add a new screen with names on it to both.
- Every SwiftUI view ships a `#Preview`.

### 10. Testing is part of the build
- Every feature ships unit tests, backend/integration tests (Supabase calls against a stubbed `URLSession`), and UI automation tests; package and backend tests run in CI and UI tests on the owner's Mac, so functionality cannot drift as features are added.
- `scripts/verify.sh` runs lint, package tests with coverage, build-for-testing, and UI tests. CI runs lint, package tests, dead code, and the backend tests on every push and pull request, and a red run blocks merging; the UI tests run on the owner's Mac on iOS 18, 26 and 27 before a release, since hosted runners can't install every simulator.
- UI tests launch with `-uitest -uitest-scenario <signedOut|browsing|needsAccount|onboarding|ready|watching|locked>`, which swaps in the offline backends so the app never touches the network and every screen is reachable. `-uitest-fail <call>` fails that offline call once per mention and `-uitest-pass <call>` lets one through, in the order given, so every error view, retry, and failed save is tested; `-uitest-slow <call>` holds a call for 2 seconds once, to test what shows while it waits. The rest are in `Shared/UITestArgument.swift`.
- Coverage gates live in `scripts/coverage-minimums.env`: package tests, the app under the full UI suite (`verify.sh uicoverage`), and the Edge Functions (run in-process by `supabase/functions/tests/invoke.ts`, with `fetch_stub.ts` reaching their failure branches).
- `scripts/verify.sh screens` tours every screen, keeping screenshots, accessibility trees, and audit findings in `.verify/screens`: by default on the smallest and largest iPhones and on iOS 18 and 26, in light, dark, and Increased Contrast, at the default and the largest text sizes. Name others in `.verify/only-screens` (`duo-light`, `ipad-dark`, `medium-dark`) before calling a screen done, add each new screen to `ScreenTourUITests`, and look at its shots. `scripts/verify.sh perf` times the launch, the scrolling, and every page.
- The full UI suite stays under 10 minutes: `ui` runs each test once, spread over iOS 18, 26, and 27 and on a different one every day, and `uiall` runs everything on all three before a release. Tests wait with `appears`, `disappears`, and `waits(for:toBe:)` (which look every 0.1 s; XCTest's own waits look again only after a second), the offline app skips UIKit's transition animations, and `scripts/verify.sh timings` lists the slowest tests and the steps inside them. One test walks through a page's related checks in one launch rather than launching the app for each.
- When behavior changes, change the test that would have caught the old behavior in the same commit; never weaken or delete a test to get green.
- New package tests use Swift Testing; XCTest is for UI and performance tests only.

### 11. Code review on request
Run a code review only when the user explicitly asks for one; never start one on your own, and never hold a push for one. When asked, run the `engineering:code-review` skill on the diff the user names using the strongest available model (a review sub-agent on Claude Fable, falling back to Opus). Review scope: functionality, UI/UX, backend, tests, performance, accessibility, and adherence to every rule here. Fix every finding, rerun `scripts/verify.sh`, and note `Reviewed: <model>` in the commit body. Commit locally in small commits; push only when the user asks.

## Additional standards

- **Error handling:** surface errors at UI boundaries with actionable copy; never swallow an error silently; a thrown error must always reach the view.
- **Optimistic UI + undo:** mutations update local state immediately, roll back on failure with an error, and offer a timed Undo for removals (watchlist, dropped, list items, unfollow, rewatch delete).
- **Networking:** typed endpoints and `Codable` models, one configured `URLSession`, cancellation honored, an on-disk cache with expiry for TMDB/Trakt/TVmaze, pagination past PostgREST's 1000-row cap.
- **Secrets:** never commit real keys; `Core/Secrets.swift` is gitignored and `Secrets.example.swift.txt` is the committed template.
- **Privacy and security:** tokens in Keychain only, no PII in logs (use `os.Logger`), privacy policy reachable without sign-in, `PrivacyInfo.xcprivacy` kept accurate, minimal permissions each with a usage string.
- **Backend:** changes to the shared Supabase project are additive-only (the web and React Native apps must keep working); every migration ships with a database test and every Edge Function with a test.
- **Localization:** all user-facing copy goes through the String Catalog; no string concatenation for sentences.
- **Concurrency safety:** no data races; shared mutable state sits behind actors or `Mutex`.
- **Git hygiene:** small, reviewable commits with imperative subjects; never commit build products, `xcuserdata`, or `.DS_Store`; never force-push shared branches without explicit confirmation.
- **Docs:** record a decision in one line in `docs/IMPLEMENTATION_PLAN.md`, replacing the line it overturns, and update this file, in the same commit as the change.

## Definition of done

A task is done only when all of these hold: it is the most iOS-native way to deliver the feature (Rule 0), it follows rules 1–11, `scripts/verify.sh` is green, new code has success and failure tests, no new lint or compiler warnings, light/dark/system and accessibility checked, any review the user asked for is done with its findings fixed, and the plan is updated.

## Feature scope (everything the web app does, the iOS way)

Every feature below is built to the standards above, starting from Rule 0, with its own module, tests, and platform-capability decision.

### Screens

| Feature | Module | Platform capabilities to adopt |
|---|---|---|
| Sign-in: Apple, passkey, email one-time code | `TVBoxAuth` | Welcome screen over a drifting `MeshGradient`, actions pinned at the bottom, passkey sheet offered on arrival, email in a sheet, one-time-code AutoFill |
| Creating an account: a username filled in from the name Apple shares, and a birthday, or connecting an account from another sign-in with an emailed code | `TVBoxAuth`, `TVBoxOnboarding` | One `Form` page with iOS's date wheels and a button within reach that says what's missing; the birthday alone for an older account; names in Settings › Edit Profile; `DeclaredAgeRange` where the law asks for it (`Features/AgeCheck`) |
| Privacy Policy (reachable before sign-in) | app `Features/Legal` | Native markup links |
| App lock, opt-in (Face ID / Touch ID / Optic ID) | `TVBoxShell` | `LocalAuthentication`, scene-phase lock, app-switcher privacy cover |
| Settings sheet: Edit Profile (photo, names, username), passkeys, notifications, appearance, spoiler shield, app lock, Report a Problem (and shake to report), privacy policy, version, sign out, delete account | app `Features/Settings` | iOS Settings layout with an account row and monogram, the system passkey sheet, Display & Brightness-style appearance previews, `providesAppNotificationSettings`, confirmation dialogs |
| Profile pictures: a photo, the camera, a Memoji or emoji, Image Playground, or initials | app `Features/Picture`, `MemberPictures`, `PictureDraft` | One sheet from the monogram on Profile and in Settings: the system photo picker, face framing with Vision, drag and pinch, the emoji keyboard's own stickers |
| Home: every show in progress at a glance (Continue Watching, Airing Soon, Caught Up), season progress, new episodes, watchlist, lists, greeting | `TVBoxHome` | Artwork tile grid with equal-height rows, service logo, a tick per episode with the seasons finished before in words, marking from the long-press menu, context menu previews, Apple's event sheet for Add to Calendar, zoom transitions, See All grids |
| Activity: what people followed are watching and did, and nothing else; follow requests, filters, reactions, the Sunday recap push | `TVBoxActivity` | Watching Now with each friend once and a page friend by friend, a card per friend per day with zooming posters, one menu for the kind shown, context menus, tab badge and unseen dots |
| Search: titles, people, moods, and plain words in one field, forgiving typos (read on the device, Apple Intelligence for the rest and checked on TMDB), a camera inside the field that finds a show from its poster, Picks for You with facts behind each and a Tune sheet that shows them rearrange as it's changed, debounced TMDB search, each service's Top 10, arrivals and departures (server-cached within the API's monthly allowance), Popular on TV Box with totals and never names, trending, service and genre filters with live counts, recent searches | `TVBoxSearch` | Service chips over the Top 10, `Tab(role: .search)`, `.searchable` with tokens and suggestions, filter sheets of service icons and chips over a preview of what is left, zoom transition |
| Show Detail: whole from its first frame, led by one card: Start Watching with the service and the watchlist beside it on a new show, then the next episode with Watch, Mark Watched, and Catch Me Up, IMDb and Rotten Tomatoes pages in the app, who rated what, genres to Search, rating (and an estimate from seasons), seasons as rings, episodes with stills and a page each, bulk mark, rewatch; rarer actions in the bar's one menu | `TVBoxShowDetail` | Stretchy hero with the show's own title art, `SFSafariViewController` zooming out of a chip, glass actions, swipe actions, context menus, zoom into each episode's page, `sensoryFeedback`, `ShareLink` |
| Profile: Diary, History, Watchlist, Dropped, Lists, Shows Rated, Watch Time, followers | `TVBoxProfile` | Swift Charts with a picked bar, haptic, and See Shows, cards that open pages, a filter sheet, swipe actions, `ShareLink` |
| Add Friends, follow requests, one Invite Friends page with a link and a code, a friend's pasted link when joining, who can see what you watch, block and report | `TVBoxSocial` | `.searchable`, a universal link, a QR code, `ShareLink`, push actions that answer a request, swipe and context-menu follow |
| Looking around before signing in: Home, Search, and show pages for a visitor, and one sign-in sheet that names what was tapped and does it afterwards | app `Features/Visitor`, `AccountGate` | The same pages as members, one place that decides what needs an account, a sheet over the page they stay on |
| First shows: what's popular on an empty Home, picks once after signing up, and Already Partway Through? on a show just started | `TVBoxSearch`, `TVBoxShowDetail`, app `Features/FirstPicks` | `PosterGrid` with `chosenMark`, wheel pickers, one Undo for all of it |
| Public Profile, Show Diary, Compare, List Detail | `TVBoxSocial` | Profile's layout with Follow and Compare, `ShareLink`, a `Gauge` and Swift Charts side by side, Music-style collages and poster grids, confirmation dialogs |
| Year in Review | `TVBoxRecap` | On Profile from December 1 through January 31 (`RecapSeason`), and in Settings and Watch Time all year. Full-screen story pages over artwork, count-up numbers, Swift Charts, haptics, `toolbarTitleMenu` year picker, zoom transition, `ImageRenderer` card through `ShareLink` |
| Import: almost any file, photo, or pasted text, from Settings or shared to TV Box | `TVBoxImport` | File importer, photo picker, document camera, Vision text and poster matching, on-device Foundation Models, document types so other apps can share to it |
| Credits, privacy link, What's New | `TVBoxShell` + app | Settings › About; What's New sheet once per update |

### Cross-cutting

- Notifications the iOS way — `TVBoxNotifications` and the `send-apns` Edge Function: APNs pushes with iOS's own permission popup once there is something to be told about (asked once more of anyone left on quiet delivery), threads per show, and a server-set badge; a toolbar bell with a system badge; a day-grouped list sheet; a notification service extension that adds the show's poster, and Follow Back and Add to Watchlist buttons that work without opening the app.
- ✅ New-episode alerts the iPhone sets for itself, one a day at the member's time, and one nudge for someone with no show — `EpisodeAlerts` in `TVBoxNotifications`, from `HomeModel.airings`.
- TMDB, Trakt, and TVmaze clients behind protocols with an on-disk cache; air dates through `EpisodeSchedule`, never TMDB's alone; pagination helper; streaming-provider resolution with group overrides; season splits through `ShowCatalog`, which every screen uses for shows and seasons — `TVBoxData`.
- Repositories for ratings, watched, watchlist, lists, dropped, started, and rewatches with optimistic updates and undo — `TVBoxData`.
- Shared Liquid Glass design system (buttons, palette, metrics, symbols, adaptive stacks, drifting meshes) — `TVBoxDesignSystem`.
- Hostless test support (fakes, fixtures) — `TVBoxTestSupport`, and the offline `-uitest` launch mode.

### Native-only

- App Intents + Siri: Log Next Episode, Log Episode, Log Up Next, What's Next (with a snippet), Open Show, Add to Watchlist, and Watch Time; App Shortcuts phrases; an indexed, `Transferable` Show entity, and a visual search for Visual Intelligence — `TVBoxIntents`. Intents run in the app (`allowedExecutionTargets`), so widgets and controls need no session of their own.
- Spotlight indexing of tracked shows through `IndexedEntity`, cleared on sign-out.
- Continue Watching widget (small, medium, large, and the three Lock Screen sizes) with a check that marks the next episode watched, and a Log Up Next control for Control Center, the Lock Screen, and the Action button — `TVBoxWidgets`, reading an App Group snapshot the app writes. No Live Activity: TV Box has no live event to follow, since episodes play in other apps.
- Handoff for Show Detail, with the show's entity on screen for Siri and Apple Intelligence; `tvbox://` links from the widgets.
- Catch Me Up, in the Up Next card: a spoiler-free retelling written on the device by Foundation Models from the summaries of the episodes watched, streamed into a sheet with the Apple Intelligence glow.

### Not ported

The web's site passcode gate, and the glass-transparency toggle (system Reduce Transparency is respected instead).
