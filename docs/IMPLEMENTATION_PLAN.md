# TV Box Native — Implementation Plan

Scope source of truth: `docs/FEATURE_PARITY_SPEC.md`.
Engineering rules: `.claude/skills/tv-box-native-development/SKILL.md`.

**How to use this file:** read it at the start of every session, work the first unchecked phase, and tick its boxes only when its exit criteria are met (`scripts/verify.sh` green, and any review the owner asked for done).

## Decisions

| Topic | Decision | Why |
|---|---|---|
| Architecture | Local Swift package `Packages/TVBoxKit`, one target per module; app target holds app wiring and feature views | Logic tests run hostless with `swift test` in seconds; constants live per module |
| Module graph | `TVBoxCore` ← `TVBoxDesignSystem`, `TVBoxData` ← feature modules; `TVBoxIntents` and widgets reuse Core, Data, and DesignSystem | No cycles; extensions can share everything they need |
| Auth | Passkey + email OTP + Sign in with Apple on Supabase Auth; account-setup state machine from the RN app | Real sessions, JWT refresh |
| Product direction | iOS native first, parity second (SKILL.md Rule 0) | Owner's standing instruction: the web defines what the app does, never how |
| Appearance | System (default), Light, and Dark chosen in Settings, opened from Profile | Rule 9 requires all three modes; settings live where iOS apps keep them |
| Siri and Shortcuts | App Intents read the app's Supabase session from a shared Keychain access group, no personal access token | One identity, nothing to copy or revoke; confirm before Phase 8 |
| Push | Direct APNs from a native-owned `send-apns` Edge Function, fired by its own trigger with its own once-only claim (`notifications.apns_pushed_at`); device tokens in the additive `apns_devices` table | Native tokens can't use the Expo relay, and the web's `send-push` keeps working untouched |
| App lock | Opt-in "Require Face ID" in Settings (off by default), with an app-switcher privacy cover while it's on | How iOS apps such as Notes and WhatsApp do it; forcing a lock on a TV tracker isn't native |
| Project files | Move targets, entitlements, and capabilities to XcodeGen (`project.yml`) so the `.xcodeproj` is generated | Adding widget and intents targets without opening Xcode; confirm before Phase A.8 |
| Not ported | Site passcode gate, glass-transparency toggle | Native app has neither a public URL nor a need to override Reduce Transparency |

## Status

Implemented: sign-in (Apple, passkey, email code), account setup (create or link), onboarding, privacy policy, the `TVBoxDesignSystem` module, offline UI-test scenarios, Supabase migrations and Edge Functions for native auth. Verified from the terminal: lint clean, 93+ package tests, ~99% package line coverage, app build, UI tests. The `TVBoxData` layer (TMDB, OMDb and TVmaze clients with a disk cache, pagination, streaming resolver, derivations, Supabase repositories, optimistic stores with undo, and season splits) is built and tested; Search and Show Detail (Phase 3) are the first screens on it. The shared database is members-only, with owner-only writes. The app shell is built iOS-native first (Rule 0): the Liquid Glass tab bar, APNs push notifications with a toolbar bell and day-grouped list, a Settings sheet (appearance, opt-in Face ID lock with an app-switcher cover, notifications, sign out), and haptics. Each tab shows a placeholder until its phase builds the screen.

## Phases

### Phase 0 — Foundation ✅
- [x] Modular package, hostless tests, lint clean, CI workflow
- CI runs the macOS job on the `xcode-27` runner image, because `macos-latest` tops out at Xcode 26.6 and crashes in the package tests

### Phase A — Standards alignment ✅
- [x] Comments reduced to one line; constants extracted for symbols, glass IDs, bullet glyph, UI-test timeouts
- [x] `MyApp` renamed `TVBoxApp`; `xcuserdata` untracked; Dependabot added; `scripts/verify.sh` added
- [x] XcodeGen: `project.yml` is the source of truth and `tv-box-native.xcodeproj` is generated and gitignored
- [x] A.0 `scripts/watch.sh` runs verification steps from chat
- [x] A.1 `scripts/verify.sh` runs end to end
- [x] A.2 Design system moved into the `TVBoxDesignSystem` package module (covered by UI tests, excluded from the coverage gate)
- [x] A.3 HTTP-stubbed tests for every Supabase backend, `EdgeFunctionClient`, payload encoding, and the client factory
- [x] A.4 SwiftLint: `no_magic_numbers`, one-line-comment and no-block-comment rules
- [x] A.5 Coverage gate (`scripts/coverage-threshold.txt`, currently 99.3%); CI runs `scripts/verify.sh all`; actions bumped
- [x] A.6 One shared `AppUser.sample` replaces the duplicate preview and test fixtures
- [x] A.7 UI tests for sign-in, account setup, onboarding, privacy, and the signed-in screen, driven by offline scenarios
- [x] A.8 XcodeGen adopted
- [x] A.9 Review gate on the full codebase (Opus; the Fable run hit a usage limit); blockers and high findings fixed, the rest listed under A.15
- [x] A.10 Periphery dead-code scan (`verify.sh deadcode`) runs in `all` and CI
- [x] A.13 Swift 6 language mode; accessibility identifiers shared with the UI tests; Reduce Motion and Dynamic Type fixes; one shared `AppEnvironment`; birthday must be picked; digits-only code entry; privacy manifest
- [x] A.14 Backend hardening migration `20261025000100_harden_account_identity.sql`: `users.email` and `auth_user_id` locked for API roles, case-insensitive unique email, stricter `claim_account_by_email`; passkey sign-in mints only for a login already linked to the account; `link-account` checks conflicts before writing; `verify_jwt = false` declared for the two pre-auth functions; local `enable_confirmations = true`
- [x] A.11 Accessibility audits and Dynamic Type, Reduce Motion, and dark-mode UI checks per screen
  - Green in CI on the `xcode-27` runner (2026-11-01). Secondary buttons use a dark-on-light / light-on-dark neutral fill, because the audit compares a button's fill with the page; the sign-in Apple and passkey buttons sit outside the morphing glass container. Audit failures attach screenshots, which CI prints into its log. Open question: the dark-mode audit screenshots came out light, so XCUIDevice appearance may not apply on the CI simulator
- [x] A.12 App icon (reused from the web app's `design/` sources) and `DEVELOPMENT_TEAM` for device builds
- [x] A.16 Applied to production and verified on 2026-10-25: the four migrations, then the `passkey-*` and `link-account` functions (`verify_jwt` off for the two login functions). The Apple provider is enabled in Auth with client ID `com.thetvbox.ios`
- [x] A.17 Web sign-in with a real Supabase session, live on 2026-10-31: passkey sign-in mints a session, passkey registration is owner-only, and new web sign-ups need an invite code and an emailed code
- [x] A.18 Members-only data. Applied to production on 2026-11-01:
  - `20261031000050_invites_and_push_registration.sql` (additive): `current_app_user_id()`, server-checked invites (Vault secret `invite_code`, 5 tries an hour), push registration RPCs that move a shared device to its current owner, `notifications.pushed_at`
  - `20261031000100_lock_down_user_data.sql`: invite required for new accounts, members-only reads, owner-only writes, push tables and notifications owner-only, no anon access to `users`
  - `20261031000200_limit_passkey_login_challenges.sql`: per-caller cap on open passkey sign-in challenges
  - `20261031000300_push_trigger_from_vault.sql`: push trigger reads its URL from Vault secret `send_push_url` and sends only the notification id
  - `20261101000100_clear_database_advisor_findings.sql`: security-definer RPCs move to a `private` schema the API doesn't serve, behind plain public wrappers with the same names; `pg_net` moves to `extensions`; the retired Expo RPC goes; server-only tables get explicit deny-all policies; `invite_attempts` gets a primary key; owner policies evaluate the caller once per query. Applied on 2026-11-01
  - `20261101000200_split_list_item_owner_policy.sql`: list owners' write rule no longer also covers reads, so list items are read through one policy. Applied on 2026-11-01
  - Rollout, one step at a time with approval: set `invite_code` (done 2026-10-31) → apply 000050 and 000200 (done 2026-10-31) → deploy `send-push`, `webauthn-authentication-verify` and `passkey-login-options` (done 2026-10-31) → publish the web app, then deploy the owner-only `webauthn-registration-*` pair, because the old web app added a new account's passkey without a session (done 2026-10-31) → wait for open tabs to reload → apply 000100 → set `send_push_url` and apply 000300 → apply 20261101000100 → deploy the web repo's Expo-free `send-push`, then run its `schema.sql` → apply 20261101000200 (all done 2026-11-01) → merge native
  - Accounts with no passkey and no linked login stay as they are; their owners sign in by email in the iPhone app
- [x] A.15 Review follow-ups:
  - Done before deploying A.14: "Confirm email" is on in production, and there are no case-insensitive duplicate emails or usernames
  - [x] Legacy RLS lockdown, built as A.18
  - [x] Rate-limit `passkey-login-options` (`20261031000200` and `_shared/native.ts`)
  - [x] Add `Localizable.xcstrings` to the app target
  - [x] Stronger tests: session swap in the link test, passkey payload fields, installed session after sign-in, Edge Function `userHandle` mismatch and register-verify failures
  - [x] Cap name lengths; treat an empty display name as missing
  - [x] `DeclaredAgeRange` evaluation: not needed while the app is TestFlight-only (decided 2026-10-31); Texas, Utah and Louisiana require age assurance for a public App Store release, so revisit before one
  - [x] The push trigger no longer hardcodes the production URL (`20261031000300`)
  - Dropped: renaming the avatar storage policies, because `storage.objects` belongs to `supabase_storage_admin` and migrations can't alter its policies; DB-trigger tests on avatars, because `storage.protect_delete()` blocks direct deletes (upload and replace are tested)

### Phase 1 — Data layer (`TVBoxData`) ✅
- [x] TMDB, OMDb, TVmaze clients behind protocols, `URLSession` + on-disk cache with expiry
- [x] Pagination helper past the 1000-row PostgREST cap
- [x] Streaming-provider resolver (deny-list, overrides) and now-watching/activity derivations ported from `showActivity.ts`
- [x] Repositories for ratings, watched, watchlist, lists, dropped, started, rewatches with optimistic update + undo
- [x] Success and failure tests for every path
- [x] Season splits, matching the web app (2026-11-01): `ShowCatalog` returns shows and seasons in the streamer's numbering (Lupin has four seasons, not TMDB's three), checks TVmaze's season sizes and records new splits through `record_season_splits`; `NextEpisodeResolver` reads seasons through it. Screens read TMDB shows through `ShowCatalog`, never `TmdbService` directly
- [x] Group feeds from every member's per-show watch totals (`episode_watched_show_summary`) instead of individual episode rows, so older finished shows don't look unfinished; started, dismissed and dropped rows are read in full
- [x] `TmdbService.discoverShows` for browsing the most popular shows on a platform or genre

### Phase 2 — App shell and system integration ✅
- [x] Liquid Glass `TabView` (Home, Activity, Search, Profile) with native search tab; the tab bar minimizes on scroll, and each tab holds a placeholder until its phase
- [x] Face ID/Touch ID app lock wired to scene phase (`TVBoxShell.AppLock`): when turned on in Settings, locks when the app goes to the background and on a cold launch, but not right after signing in; falls back to the device passcode
- [x] Notifications in `TVBoxNotifications`: APNs pushes, a toolbar bell with the unseen badge, and a list that marks everything seen and clears what was seen over a day ago (see the hardening below)
- [x] Appearance setting (System/Light/Dark) with persistence, in Settings
- [x] Design system audited for Dynamic Type, contrast, VoiceOver: accessibility audits cover Home, Settings (light, and dark at the largest text size), Search, the lock screen, and the notifications list

### Native-first hardening of Phases 0–2 (Rule 0, 2026-11-01)
Reviewed every finished screen and service against Rule 0; what changed and what it replaced from the web:
- [x] Notifications are APNs pushes: quiet (provisional) delivery from the first launch, an in-context card on Home to turn on banners, device tokens registered per environment, grouped by thread, the badge set by the server, and taps open the list. Replaces the web's polled bell. Server: `20261102000100_apns_push.sql` and the `send-apns` Edge Function
- [x] The bell is a native toolbar button with a system badge, on Home and Activity; the list is a sheet with detents, day sections, unread dots, poster thumbnails, and pull to refresh. The 60-second polling is gone: the count refreshes when the app comes to the front and when a push arrives
- [x] Settings moved out of the Profile tab into a Settings sheet behind a gear button, laid out like iOS Settings: Appearance, Require Face ID, Notifications (with a link to the system settings, and iOS Settings links back into the app), Privacy Policy, version, and Sign Out with a confirmation
- [x] App lock is opt-in, names the device's biometry (Face ID, Touch ID, or Optic ID), and covers the app in the app switcher while it's on
- [x] Haptics: success on unlock and sign-in, error on a failed sign-in or code, selection on appearance changes
- [x] Sign-in leads with the real app icon instead of the web's pulsing glow badge
- [x] The app icon is a layered Liquid Glass `AppIcon.icon` (background gradient, TV screen, glass play button) that iOS renders in light, dark, clear, and tinted; its layers live in `design/app-icon/`
- [x] A tighter public surface in `TVBoxNotifications` and `TVBoxShell`: only what the app uses is public, and tests reach the rest through `@testable`
- Production push is live (2026-11-07): the APNs key and `APNS_KEY_P8`/`APNS_KEY_ID`/`APNS_TEAM_ID` secrets are set, `20261102000100_apns_push.sql` is applied, `send-apns` is deployed, and Vault `send_apns_url` is set. Still the owner's: enable Push Notifications on the `com.thetvbox.ios` App ID if automatic signing doesn't
- Later phases pick up the rest of Rule 0 where they build the screens: a rich-notification service extension with posters and actions (Phase 8), a Now Watching `tabViewBottomAccessory` (Phase 4), Spotlight and App Entities (moved to Phase 8), widgets, Live Activities, and background refresh for new-episode alerts (Phase 8), and an offline SwiftData copy of the member's library (open)

### Phase 3 — Search and Show Detail ✅
- [x] Hero, rating (half-star, drag), quick actions, overall progress, streaming + override
- [x] Seasons/episodes, mark watched (dated/undated), bulk mark with undo, rewatch log
- [x] Progress side effects (un-dismiss, un-drop, remove from watchlist)
- [x] Search: debounced TMDB search and this week's trending (facets stay in Phase 4)

Native choices (Rule 0), and what they replace from the web:
- Search is the tab bar's search tab, with the search field always showing under the large title (iOS 27 doesn't yet show it in the tab bar reliably; revisit when it does); typing pauses 350 ms before TMDB is asked, and a newer query cancels the older one so a stale answer never lands. Posters open Show Detail with the iOS zoom transition instead of a page change
- Show Detail is one native `List`: a full-bleed backdrop that stretches when pulled down and fades into the page, the poster rising out of it beside the name, and the title appearing in the bar once the hero scrolls away; equal Liquid Glass buttons for Now Watching, Watchlist, Lists, and Drop (behind More) in a `GlassEffectContainer`, stacked as rows at accessibility text sizes
- Opening a show records any season split TVmaze shows that the group hasn't yet, then reopens it in the streamer's numbering
- The star rating is one control: tap or slide across in half stars, tap the same rating to clear it, and VoiceOver swipes up or down by half a star
- Episodes use swipe actions (Watched, Up to Here) and a long-press menu (Watched On…, Date Unknown, Up to Here, Mark Unwatched) instead of the web's buttons and dialogs; dates come from a graphical calendar sheet, and Mark All, Mark Season, and Log Rewatch are menus (Today, On a Date…, Date Unknown)
- Undo is a Liquid Glass toast shared by every change in the member's library, and VoiceOver announces it; haptics confirm watched episodes, a finished show, ratings, and status changes
- Where to watch is a searchable sheet of the region's services, sorted by popularity there; the group's choice is marked "Set by your group"
- Lists are a sheet with checkmarks and a New List field that starts the list with the show on it
- Share uses `ShareLink` with the web link; the member's library (`UserLibrary`) outlives the app lock, and so does the Search navigation stack
- Spotlight, App Entities, and Handoff for shows move to Phase 8 with the rest of the system integrations; the offline SwiftData copy of the library is still open

### Phase 4 — Home and Search
- [ ] Home: Now Watching tiles, season progress capsules, new-episode banners, time-of-day greeting
- [ ] Search: platform/genre facets with live counts (debounced search and trending shipped in Phase 3)

### Phase 5 — Profile, follows, members
- [ ] Profile: stats, rating histogram, Diary, History, Watchlist, Dropped, Lists, Credits, What's New
- [ ] Follow/unfollow with optimistic update and undo; Members directory

### Phase 6 — Social screens
- [ ] Activity feed (Following/Everyone, filters), Public Profile, Show Diary, Compare, List Detail

### Phase 7 — Year in Review
- [ ] Recap stats and Swift Charts visuals, year switcher, shareable card

### Phase 8 — Native-only capabilities
- [ ] `TVBoxIntents`: log episode watched, log next episode, what's next; App Shortcuts phrases; Show/Episode entities
- [ ] Spotlight indexing of tracked shows
- [ ] Continue Watching widget (small, medium, Lock Screen); Control Center control; Live Activity where it fits
- [x] APNs device tokens, `send-apns`, and permission onboarding (moved into the Phase 0–2 hardening)
- [ ] Rich notifications: a service extension that adds the show's poster, and actions such as Follow Back
- [ ] Share via `Transferable`; Handoff

### Phase 9 — Hardening and release
- [ ] Accessibility audits on every screen
- [ ] Instruments and hitch-metric pass for scrolling and animation
- [ ] Full UI suite green in CI; coverage report reviewed
- [ ] Strongest-model review when the owner asks for it; fixes applied
- [ ] TestFlight build

## Every phase includes
Platform-capability decision, success and failure tests, UI tests, light/dark/system and accessibility checks, `scripts/verify.sh` green, and a review only when the owner asks for one.

## Open items
- `.periphery.yml` leaves the parts of `TVBoxData` no screen uses yet out of the dead-code report, file by file (narrowed in Phase 3, now that Show Detail and Search use the rest), plus the UI tests' offline backends; drop each file from the list as Phases 4-8 start using it
- 2026-11-07, local run at the end of Phase 3: lint, package tests and coverage (99.75%), the app build, the full UI suite with the new Search and Show Detail tests and accessibility audits, and the dead-code scan all pass
- 2026-11-07, local run on the owner's Mac (iPhone 18 Pro Max, iOS 27.2) at the end of Phase 2: lint, package tests, coverage, the app build, the full UI suite with accessibility audits, the dead-code scan, and the backend tests (database and Edge Functions) all pass. Phases 0, A, 1, and 2 are done
- `swift-crypto` 5.x is available (resolved 4.5.2), but `supabase-swift` 2.55.5 still caps it below 5.0; it moves when Supabase lifts the cap.
- The CI dead-code scanner (Periphery) is deprecated in Homebrew, which disables the formula on 2027-08-12; replace or reinstall it another way before then.
- `AppleCredential(ASAuthorization)` is the one line of package code that cannot run without a real Apple credential, so the gate sits just under 100%.
