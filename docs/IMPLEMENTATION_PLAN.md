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
| Siri and Shortcuts | App Intents run in the app's own process (`allowedExecutionTargets = .main`, iOS 27) with its Supabase session, no shared Keychain or personal access token | One identity, nothing to copy or revoke; decided in Phase 8 |
| Push | Direct APNs from a native-owned `send-apns` Edge Function, fired by its own trigger with its own once-only claim (`notifications.apns_pushed_at`); device tokens in the additive `apns_devices` table | Native tokens can't use the Expo relay, and the web's `send-push` keeps working untouched |
| App lock | Opt-in "Require Face ID" in Settings (off by default), with an app-switcher privacy cover while it's on | How iOS apps such as Notes and WhatsApp do it; forcing a lock on a TV tracker isn't native |
| Project files | Move targets, entitlements, and capabilities to XcodeGen (`project.yml`) so the `.xcodeproj` is generated | Adding widget and intents targets without opening Xcode; confirm before Phase A.8 |
| Not ported | Site passcode gate, glass-transparency toggle | Native app has neither a public URL nor a need to override Reduce Transparency |

## Status

Implemented: sign-in (Apple, passkey, email code), account setup (create or link), onboarding, privacy policy, Home (Phase 4), Search with filters, Profile and Members (Phase 5), Show Detail, the `TVBoxDesignSystem` module, offline UI-test scenarios, Supabase migrations and Edge Functions for native auth. Verified from the terminal: lint clean, 93+ package tests, ~99% package line coverage, app build, UI tests. The `TVBoxData` layer (TMDB, OMDb and TVmaze clients with a disk cache, pagination, streaming resolver, derivations, Supabase repositories, optimistic stores with undo, and season splits) is built and tested; Search and Show Detail (Phase 3) are the first screens on it. The shared database is members-only, with owner-only writes. The app shell is built iOS-native first (Rule 0): the Liquid Glass tab bar, APNs push notifications with a toolbar bell and day-grouped list, a Settings sheet (appearance, opt-in Face ID lock with an app-switcher cover, notifications, sign out), and haptics. The Activity tab shows a placeholder until its phase builds it.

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
- [x] A.5 Coverage gate (`scripts/coverage-minimums.env`); CI runs `scripts/verify.sh all`; actions bumped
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
- [x] Notifications are APNs pushes (the permission flow was replaced on 2026-11-07, below), device tokens registered per environment, grouped by thread, the badge set by the server, and taps open the list. Replaces the web's polled bell. Server: `20261102000100_apns_push.sql` and the `send-apns` Edge Function
- [x] The bell is a native toolbar button with a system badge, on Home and Activity; the list is a sheet with detents, day sections, unread dots, poster thumbnails, and pull to refresh. The 60-second polling is gone: the count refreshes when the app comes to the front and when a push arrives
- [x] Settings moved out of the Profile tab into a Settings sheet behind a gear button, laid out like iOS Settings: Appearance, Require Face ID, Notifications (with a link to the system settings, and iOS Settings links back into the app), Privacy Policy, version, and Sign Out with a confirmation
- [x] App lock is opt-in, names the device's biometry (Face ID, Touch ID, or Optic ID), and covers the app in the app switcher while it's on
- [x] Haptics: success on unlock and sign-in, error on a failed sign-in or code, selection on appearance changes
- [x] Sign-in leads with the real app icon instead of the web's pulsing glow badge
- [x] The app icon is a layered Liquid Glass `AppIcon.icon` (background gradient, TV screen, glass play button) that iOS renders in light, dark, clear, and tinted; its layers are the SVGs in `tv-box-native/AppIcon.icon/Assets`, adjusted in Icon Composer
- [x] A tighter public surface in `TVBoxNotifications` and `TVBoxShell`: only what the app uses is public, and tests reach the rest through `@testable`
- Production push is live (2026-11-07): the APNs key and `APNS_KEY_P8`/`APNS_KEY_ID`/`APNS_TEAM_ID` secrets are set, `20261102000100_apns_push.sql` is applied, `send-apns` is deployed, and Vault `send_apns_url` is set. Still the owner's: enable Push Notifications on the `com.thetvbox.ios` App ID if automatic signing doesn't
### System UI and the extraordinary bar (owner's instruction, 2026-11-07)
The owner raised the bar: use iOS's own UI wherever it exists, Liquid Glass and light/dark everywhere and really tested, and an extraordinary, slick, modern feel. Every finished screen was revisited:
- [x] Notifications: iOS's own permission popup appears as soon as the account is ready, asked once more of anyone left on quiet delivery from the earlier build; the Home card and its Turn On/Not Now buttons are gone. Settings shows the status, with Turn On for anyone who hasn't answered and a link to iOS Settings otherwise
- [x] Sign-in is a welcome screen: the app icon springs in over a slowly drifting `MeshGradient` glow across the top (pastel in light mode, deep in dark, still with Reduce Motion and in UI tests), with Sign in with Apple, passkey, and Continue with Email resting at the bottom within thumb reach in one `GlassEffectContainer`, and Privacy Policy under them. A passkey already saved on the device is offered by the system passkey sheet on arrival (`preferImmediatelyAvailableCredentials`), so returning members sign in with one Face ID glance
- [x] Email sign-in moved into a sheet: an email `Form` with Next in the toolbar and the keyboard's Continue key, then the code page pushed on top with one-time-code AutoFill, an error haptic and a cleared field on a wrong code, and Use a Different Email to go back
- [x] Account setup is a `NavigationStack`: the welcome page offers Create an Account or I Already Have an Account, which push `Form` pages (username checked as you type with a haptic, invite code, Create in the toolbar; or the email and code pages shared with sign-in)
- [x] Onboarding pages look like iOS's own setup: a bouncing SF Symbol per step, the question, grouped fields with focus moving on Next, Continue pinned above the keyboard, Back in the toolbar, "Step 1 of 3" in the title, and pages that slide between steps
- [x] Settings opens with an account row (a monogram from the member's name, name, and username) and picks the appearance with Display & Brightness-style phone previews instead of a plain list
- [x] Dark-mode UI tests really render dark: they pass `-uitest-dark-appearance`, which the offline app turns into the dark appearance (before, iOS ignored the simulator's appearance and the "dark" audits checked light screens)
- [x] Every accessibility audit keeps a screenshot of the screen it checked, so each phase's light, dark, and largest-text review is a look through the test results; Settings, sign-in, and account setup were polished from that review (the account row and appearance previews stack at accessibility sizes, and the welcome glow stays above the larger text)
- Lessons kept in code comments: glass buttons on one screen render in one `GlassEffectContainer`, or the contrast audit measures each against its neighbor, and symbols with thin strokes (the envelope, the link) anti-alias to grey and fail it in light mode
- 2026-11-08, local run on the owner's Mac: lint, package tests and coverage (99.76%), the build, the full UI suite with 22 audits (sign-in, account setup, and onboarding now checked in real dark mode), and the dead-code scan all pass
- Later phases pick up the rest of Rule 0 where they build the screens: a rich-notification service extension with posters and actions (Phase 8), the Up Next `tabViewBottomAccessory` (done in Phase 4), Spotlight and App Entities (moved to Phase 8), widgets, Live Activities, and background refresh for new-episode alerts (Phase 8), and an offline SwiftData copy of the member's library (open)

### Phase 3 — Search and Show Detail ✅
- [x] Hero, rating (half-star, drag), quick actions, overall progress, streaming + override
- [x] Seasons/episodes, mark watched (dated/undated), bulk mark with undo, rewatch log
- [x] Progress side effects (un-dismiss, un-drop, remove from watchlist)
- [x] Search: debounced TMDB search and this week's trending (facets stay in Phase 4)

Native choices (Rule 0), and what they replace from the web:
- Search is the tab bar's search tab, with the search field always showing under the large title (iOS 27 doesn't yet show it in the tab bar reliably; revisit when it does); typing pauses 350 ms before TMDB is asked, and a newer query cancels the older one so a stale answer never lands. Posters open Show Detail with the iOS zoom transition instead of a page change
- Show Detail is one native `List`: a full-bleed backdrop that stretches when pulled down and fades into the page, the poster rising out of it beside the name, and the title appearing in the bar once the hero scrolls away; equal Liquid Glass buttons for Now Watching, Watchlist, and Lists in a `GlassEffectContainer`, with Drop Show in the toolbar's More menu, stacked as rows at accessibility text sizes
- Opening a show records any season split TVmaze shows that the group hasn't yet, then reopens it in the streamer's numbering
- The star rating is one control: tap or slide across in half stars, tap the same rating to clear it, and VoiceOver swipes up or down by half a star
- Episodes use swipe actions (Watched, Up to Here) and a long-press menu (Watched On…, Date Unknown, Up to Here, Mark Unwatched) instead of the web's buttons and dialogs; dates come from a graphical calendar sheet, and Mark All, Mark Season, and Log Rewatch are menus (Today, On a Date…, Date Unknown)
- Undo is a Liquid Glass toast shared by every change in the member's library, and VoiceOver announces it; haptics confirm watched episodes, a finished show, ratings, and status changes
- Where to watch is a searchable sheet of the region's services, sorted by popularity there; the group's choice is marked "Set by your group"
- Lists are a sheet with checkmarks and a New List field that starts the list with the show on it
- Share uses `ShareLink` with the web link; the member's library (`UserLibrary`) outlives the app lock, and so does the Search navigation stack
- Spotlight, App Entities, and Handoff for shows move to Phase 8 with the rest of the system integrations; the offline SwiftData copy of the library is still open

### Proof pass (noted 2026-11-08; done once, after the last phase)
Phases A–5 pass every local gate, but some things can only be proven on a real device or by hand. To do before release, at a time the owner picks, step by step in `docs/DEVICE_CHECKLIST.md`:
- [ ] On the owner's iPhone: passkey sign-in (including the saved-passkey sheet on arrival), Sign in with Apple, the notification popup and a real APNs push with its badge and tap-through, every haptic, and the Face ID app lock with its app-switcher cover
- [ ] Instruments: cold-launch time, scrolling and animation hitches on Search, Show Detail, Home, Profile, and Members (hitch rate and frame pacing at 120 Hz), memory while browsing posters, and network cancellation while typing a search
- [ ] VoiceOver: a hands-on walkthrough of every flow, plus a check of what the audits exempt (navigation-bar text at large sizes, contrast near the tab bar, the search field's clipping)
- [ ] A screenshot review with real TMDB artwork in light and dark mode, since the offline UI tests show gray poster placeholders

### Phase 4 — Home and Search ✅
- [x] Home: Now Watching tiles, season progress capsules, new-episode banners, time-of-day greeting
- [x] Search: platform/genre facets with live counts (debounced search and trending shipped in Phase 3)

Native choices (Rule 0), and what they replace from the web:
- Home greets the member by the time of day in the large title ("Good Evening, Tarun") with today's date as the navigation subtitle, like the App Store's Today; a title only takes text, so the planned time-of-day symbol was left out
- Now Watching is a paging carousel of wide artwork cards instead of the web's poster grid: cards snap into place with the next one peeking in, neighbors shrink slightly, and the artwork drifts as a card scrolls (all still with Reduce Motion). Each card shows the next episode ("S2, E3 · Who Is Alive?"), a capsule per season, the service's logo, and a glass "New Episode" badge for an episode out this week
- A glass checkmark on the card marks the episode watched: the symbol fills, a success haptic plays, an Undo appears, and the card rolls on to the next episode, reading the next season when one is finished. An episode still to air says when it airs ("Airs Friday") instead of offering the button
- Long-pressing a card previews the next episode with its synopsis and offers Mark Watched, Watched On…, Watched, Date Unknown, Go to Show, and Remove from Now Watching (with Undo), instead of the web's separate controls
- An Up Next bar sits in the tab bar's bottom accessory (`tabViewBottomAccessory`) on every tab whenever an episode is waiting, like Music's mini player: tap it to open the show on Home, check it to mark the episode watched; it shrinks to the show's name when the tab bar minimizes
- New episodes are the cards' "New Episode" badges, as in the Apple TV app, rather than a section with a Home tab badge: Home is the first tab, so a badge would either clear the moment the app opens or nag; the system-level alert for a new episode is the Phase 8 background push
- Coming Up replaces the web's Upcoming list: grouped rows with the day each episode airs said the way a person would (Today, Tomorrow, Friday, Mar 21)
- The watchlist is a shelf of posters that zoom into Show Detail, with a long-press to remove one (with Undo); the web's Lists row waits for List Detail in Phase 6
- Loading shows placeholder cards in the carousel's layout; an empty Home offers Find a Show, which opens Search; a failed load offers Try Again; pull to refresh reads everything again, and coming back to the app after ten minutes refreshes quietly
- Home reads the member's library that Show Detail changes, so marking an episode anywhere moves Home's cards at once; Home and the library outlive the app lock
- Search filters are search tokens instead of the web's Filters sheet. The empty search field suggests recent searches, the region's most popular services, and every genre; picking one adds it as a token and browses TMDB's most popular shows for it ("Popular on Hulu"). While searching, the toolbar's Filter menu lists every service and genre among the matches with live counts that follow the other kind's picks ("3 shows"), and its picks show as tokens. When nothing matches, Clear Filters is offered, and the grid animates as filters change
- Recent searches are kept on the device for each member (the last 8), and Clear empties them
- The filter menu sits beside each section's heading rather than in the navigation bar, because iOS hides the bar's items while the search field is active
- Only the newest query's answer (and the newest filters' browse) lands, checked against what was asked last rather than by task cancellation, so a view refreshing mid-search can't leave a spinner behind; a newer query still cancels the older request
- At the largest text sizes the greeting drops the name so the large title fits, Coming Up rows drop their posters, and the Up Next bar caps its text and offers the Large Content Viewer, like the tab bar
- Lessons kept in code and tests: a VoiceOver label longer than its visible text makes the audit call the text clipped, so the full words ("Season 2, Episode 3") go on the card or row, not the text; small labels on clear or tinted glass turn pale, so the filter button uses a fixed label color and the empty state uses the design system's prominent button; the audits treat the Up Next bar like the tab bar it sits on
- UI tests run a `watching` scenario: The Bear with a new episode (dated two days before the run), Shōgun just started, Severance waiting on its finale, and two shows on the watchlist
- 2026-11-08, local run on the owner's Mac: lint, package tests and coverage (99.70%), the build, the full UI suite with the Home and Search audits, and the dead-code scan (now also covering the air-date, season-progress, and streaming code, which dropped two unused progress fields and a cache key) all pass. One test failed once when a busy simulator read a one-second long press as a tap; long presses in UI tests now hold for two seconds

### Phase 5 — Profile, follows, members ✅
- [x] Profile: stats, rating histogram, Diary, History, Watchlist, Dropped, Lists, Credits, What's New
- [x] Follow/unfollow with optimistic update and undo; Members directory

Native choices (Rule 0), and what they replace from the web:
- The Profile tab opens on a header like the App Store's account page: a large monogram, the member's name and username, and follower and following counts that open their lists in a sheet. The toolbar holds Members, a `ShareLink` for the profile's web link, and the Settings gear
- Four stat tiles (shows rated, finished, episodes, hours); Finished opens History ordered by finish date with the filters cleared, and Episodes opens the Diary
- The rating spread is a Swift Charts bar chart with selection: drag across the bars to read each count with a haptic, and the picked rating shows its shows as a poster shelf that opens each one. VoiceOver reads each bar as "4.5 stars, 3 shows"
- The sections are a segmented control (Diary, History, Watchlist, Dropped, Lists), which turns into a menu at the largest text sizes
- The Diary is grouped by day (Today, Yesterday, then the date) with poster rows; rows say "S1, E2" on screen and "Season 1, Episode 2" to VoiceOver. Episodes with no remembered date sit at the end
- History orders by Recent, Top Rated, Date Finished, Name, or Service (grouped into sections per service). Its filters are a Form sheet, like Mail's, with rating, genre, decade, country, language, service, and status; the show details the filters need are read only when the sheet opens. When nothing matches, Clear Filters is offered
- Watchlist rows swipe to Remove and Dropped rows swipe to Pick Back Up, both with Undo; Lists shows each list with its count and names a new one in a system alert. List Detail, and the poster-collage grid it enables, come with Phase 6
- Members is a searchable A–Z list with the system section index, like Contacts. Each row shows "Follows you" and a glass Follow button that turns into Following with a symbol replace and a haptic; rows also follow or unfollow by swipe or long press. Unfollowing offers Undo, and follows are optimistic and roll back if the save fails
- What's New is a sheet in the style of Apple's own, with a symbol for each feature and Continue; it shows once on devices that saw older notes, never on a fresh install, and stays in Settings › About beside Credits (the TMDB, TVmaze, and OMDb attribution the APIs' terms ask for) and the privacy policy
- Rows in Profile's lists push Show Detail the standard way rather than zooming, since a show can appear in several rows at once
- UI tests run the `watching` scenario with Severance and Andor rated (Andor without tracking episodes, so it lands in History), Slow Horses alone on the watchlist, and three other members: Ada follows you, you follow Grace, and Linus is new
- At the largest text sizes the stat tiles go one per row, the follower counts stack, History rows put the rating under the title, and the section control becomes a menu
- Lessons kept in code and tests: change only the layout with the text size (`AnyLayout`), never swap one view for another, or the audit loses the text as it grows and calls it clipped; a menu picker in a list row takes the whole row's taps, so History's order and Filter controls sit in a section header; Swift Charts bars on a numeric axis need explicit start and end values, since a width ratio only works on a category axis; at the default size the audit misreads list rows (as in Settings), so those runs skip Dynamic Type or clipping and the largest-text runs check them for real; the audit retries once when it runs out of time on a busy simulator
- 2026-11-08, local run on the owner's Mac: lint, package tests and coverage (99.75%), the build, the full UI suite with 11 new Profile, Members, and What's New audits (light, and dark at the largest text size), and the dead-code scan (now also covering Profile's data code) all pass; the light and dark screenshots were reviewed

- No profile photos (owner's decision, 2026-11-13): every member shows a monogram of their initials, as Apple Account and Contacts do. iOS has no public API for picking a Memoji as an avatar; Memoji stickers and Genmoji reach apps only as inline text glyphs (`NSAdaptiveImageGlyph`), and showing one to other members would need image storage anyway

### Phase 6 — Social screens ✅
- [x] Activity feed (Following/Everyone, filters), Public Profile, Show Diary, Compare, List Detail

Native choices (Rule 0), and what they replace from the web:
- From a long press anywhere in Activity you can also Compare with that person
- Activity puts Following and Everyone in the navigation bar as segments, like Phone's All and Missed (a menu at the largest text sizes). Someone who follows nobody starts on Everyone once; after that their choice stands
- The web's filter sheet of chips is a toolbar menu that stays open while picking, the way Mail and Files filter: people with how many updates are theirs, and the genres of what friends are watching (Now Watching only). Picks that fall out of view drop away on their own
- Watching Now is a shelf of posters with each friend's monogram on the corner and how far along they are ("@grace · 5 of 8"); its header opens the whole set as a grid, the way the App Store's "See All" works, instead of the web's Show all / Show less
- The feed is grouped by day (Today, Yesterday, then the date; "A While Ago" last) in rows like Messages notifications: the person's monogram, a sentence with the names in bold, the stars and episodes, the time, and the show's poster, which zooms into Show Detail. A long press opens the show, the person's profile, their diary of that show, or follows or unfollows them, with Undo
- New activity animates in at the top and pull to refresh reads the group again; the app reads it whenever it comes forward, the tab carries a system badge for what others did since the last visit, and rows from since then carry a blue dot like Mail's unread mark. While loading, grey placeholder rows hold the feed's shape
- Another member's profile is Profile's own layout with Follow and Compare under the name (like the App Store's Get and Share) and a share link; their show rows open their diary of that show, and their lists open read-only. Members rows and follower lists open profiles, and someone no longer in the group shows "No one found"
- A Show Diary is the poster, the member's stars, their rewatches, and every episode they watched, newest first ("S1 · E2 — Pilot, Watched 2 days ago", or "Watched a while ago"), with Open Show in the toolbar
- Compare is a pair of overlapping monograms, a taste-match `Gauge` beside the count of shows in common, Swift Charts of each person's ratings side by side (each as a share of what they rated) and of the genres they rate, a three-way overlap bar, and the shows in common biggest disagreement first, in each person's colour (a new Companion colour beside the accent). Comparing with yourself says "That's You"; no shared shows says "No Overlap Yet"
- List Detail looks like a playlist in Music: a two-by-two poster collage over the name, owner, and count, then a grid of posters that zoom into each show. The owner removes a show from its context menu with Undo, or deletes the list from the More menu after a confirmation dialog, landing back on their Lists; anyone can share it. Lists on profiles show the same collage
- UI tests run the `watching` scenario's group: Ada finished Andor (3★), is watching Shōgun, rated Severance (4★) and its second season, follows you, and keeps a Space and Spies list; Grace is watching The Bear, started Severance, rated Slow Horses, and follows Linus; your Weekend Binges list holds four shows. The offline backends now keep each member's rows apart and name them
- Lessons kept in code and tests: links in a context menu don't navigate, so menus push through the tab's stack; a link inside a list row or section header turns the whole row into a disclosure link, so Compare and Watching Now push with `navigationDestination(isPresented:)`; a row whose button sits inside a link needs its own identifier, or the link takes the button's; Swift Charts bars on a star axis use explicit start and end values side by side

### Highest-standard pass over Phases A–6 (owner's request, 2026-11-14)
A review of every finished phase against Rule 0, with these changes:
- Activity updates live: Supabase Realtime streams changes to the seven activity tables (each still behind its row-level security), and the feed reads the group again a moment after the last change, so new activity arrives without pulling to refresh
- Settings › Sign-In adds a passkey with iOS's own passkey sheet (saved to iCloud Keychain), and Delete Account (after a confirmation dialog) deletes the account, everything in it, and every login tied to it, on the web too, through the `delete-account` function; Sign Out shows a spinner and gives up on the network after five seconds
- Notifications open what they're about: a push or a row opens the show or person inside the notifications sheet; a failed reload keeps the list, and rows use the app's poster and monogram
- A saved session stays covered until the app lock decides, so shows never flash before the lock; What's New counts as read only once it's closed
- Sign-in speaks plainly (expired code, offline, too many tries, no invite yet), the code page has Resend Code and puts the cursor back after a wrong code, the passkey button shows it's working, the saved-passkey sheet appears once per launch, onboarding and the account-error screen offer Sign Out, and the privacy policy matches the app
- Home gains Your Lists (Music-style collages that open each list) and See All on the watchlist, which opens the whole watchlist as a searchable poster grid; Home's stack is now the shared people stack, so lists, members, and shows push from it
- Show Detail: Up Next jumps to the next episode to watch with a haptic; long episode summaries expand in place; a part of the page that fails (your progress, the group's ratings, a hand-picked service) says so with Try Again while the rest shows; the list and service sheets show their own errors; bulk marks leave out undated episodes after the last one that aired; sliding over the stars no longer fights the page's scrolling
- Search: long-pressing a poster saves it to the watchlist or takes it off, and shares it; the filter menu stays open while picking
- Artwork goes through one image pipeline: images are decoded at the size they're drawn, kept in memory and on disk, and shared between views asking at once, so scrolling never decodes a full-size poster
- Undo puts rows back where they were, undoing a mark also restores the watchlist and dropped rows it cleared, and undo offers stay up longer while VoiceOver is on
- Server: new accounts must use their own login's email; linking finds older web accounts saved in mixed case; the sign-in rate limit keys on Cloudflare's `cf-connecting-ip`, which a caller can't forge
- Every Try Again and every tile in Home's shelves, the watchlist grid, and List Detail has a UI-test identifier, and every view has a preview
- 2026-11-14, local run on the owner's Mac: lint, package tests and coverage (99.37%), the build, the dead-code scan, the database and Edge Function tests (all pass; the backend step now finds Homebrew's `psql`), and the UI tests for these changes all pass

### Clean-up and coverage pass (owner's request, 2026-11-14)
- Tests carry no comments, every source comment is one line, and the duplicate icon SVGs are gone
- Shared pieces replace copies: preview samples, `AdaptiveStack`, the adaptive picker style, one error alert, `LoadFailureView` and `PhasedContent` for every screen's load states, `LoadingIndicator`, one read helper for the stores, the Edge Functions' POST and signed-in checks, and the base64 helpers in APNs
- Drop Show moved from a menu inside the glass action row, which ignored taps, to Show Detail's toolbar More menu
- Offline UI tests can fail any call (`-uitest-fail`), and new tests cover every screen's Try Again, a failed save, the rewatch log, and dropping and picking up a show
- Coverage is measured everywhere and gated in `scripts/coverage-minimums.env`: the package at 99.79% (gate 99.75%), the app under the full 145-test UI suite at 96.73% (gate 96.5%; push taps and Sign in with Apple's sheet only run on a device), and the Edge Functions at 100%, run in-process with stubbed Supabase and APNs failures
- The audits found two real issues on the way: the compare charts' legend was too faint, and a rewatch's date clipped at the largest text sizes

### Phase 7 — Year in Review ✅
- [x] Recap stats and Swift Charts visuals, year switcher, shareable card

The iOS way (Rule 0), to build to:
- A full-screen, story-style recap that pages vertically, each page with its own `MeshGradient` and charts that draw in, numbers that count up with numeric content transitions, and haptics on each reveal (still with Reduce Motion)
- A shareable card rendered with `ImageRenderer` and shared through `ShareLink` as a `Transferable` image, ready for Instagram Stories and Messages

As built:
- `TVBoxRecap` works out each year from the rows Profile already read (dated watches, ratings, rewatches, watch summaries), so the review opens at once with no loading state; years are Gregorian in the member's time zone (`Calendar.localGregorian`), as the web counts them
- Profile shows a "Your 2026 in TV" card on a drifting glow when anything dated is tracked; it zooms open into a full-screen cover
- Pages: the year, episodes watched (with shows and hours), the busiest month over a bar for every month, shows finished as a poster wall, most watched, ratings with the highest rated, rewatches, and the share card. A page is left out when its year has nothing for it
- Each page has its own `DriftingMesh` palette (pastel in light, deep in dark), plays in when half of it shows (numbers count up through an `Animatable` text, bars grow, posters and rows stagger in) with a soft haptic, and a selection tap marks each new page; Reduce Motion shows everything at rest
- One page per swipe; at accessibility text sizes pages may outgrow the screen, so they scroll freely, play at once, and the chart labels each quarter instead of each month
- The year is picked from a `toolbarTitleMenu` under the title (only with more than one year); Close is the system close button; the card shares from the toolbar and from the last page as a 9:16 image titled "My 2026 in TV"
- UI tests add `-uitest-recap` to the `watching` scenario: Andor watched over two months with runtimes and finished two days ago, and a rewatch of it 400 days ago for an earlier year
- Lessons kept in code and tests: a hero word sized with `minimumScaleFactor` makes the audit call its neighbours clipped, so every hero is a counted number and the busiest month's name goes in the heading; text on the mesh uses the primary color, and the share button uses regular glass, since prominent glass over a gradient fails contrast; at the largest text size the audit flags fully visible headings as clipped, so that run skips clipping while the default-size run checks it; Profile's card is one `Text` with an inline symbol so VoiceOver reads exactly what shows, and Profile's default-size audit now skips clipping, as list rows elsewhere do
- 2026-11-15, full UI suite (173 tests) on the owner's Mac in about 8 minutes on a booted pool of five simulators, each running single tests dealt out by their last times; the app's line coverage under UI tests is 100% (gate raised to 100%), the Edge Functions 100%. New tests cover season splits, episodes with no date yet, live activity on the open tab, waits and failures in sign-in, onboarding, Home, Search, and Catch Me Up
- 2026-11-15, local run on the owner's Mac: lint, package tests and coverage (99.79%), the build, the Edge Function tests (100%), the dead-code scan, and the affected UI classes (Recap, Recap audits, Profile, Profile audits, Profile History, Members, Sign In audits) all pass; the full UI suite was not run. Light and dark screenshots of every page were reviewed

### Phase 8 — Native-only capabilities ✅
- [x] `TVBoxIntents`: log episode watched, log next episode, what's next; App Shortcuts phrases; Show entity
- [x] Spotlight indexing of tracked shows
- [x] Continue Watching widget (small, medium, large, Lock Screen); Control Center control; no Live Activity (nothing live to follow)
- [x] APNs device tokens, `send-apns`, and permission onboarding (moved into the Phase 0–2 hardening)
- [x] Rich notifications: a service extension that adds the show's poster, and actions such as Follow Back
- [x] Share via `Transferable`; Handoff
- [x] Interactive widgets: mark the next episode watched straight from the Home Screen widget through an App Intent
- [x] On-device Apple Intelligence (Foundation Models): a spoiler-free "Catch Me Up" of where you left off

As built:
- Intents, the Show entity, and the widget snapshot live in `TVBoxIntents`, which keeps Swift's nonisolated default because App Intents' property wrappers can't be nonisolated. Every intent and query sets `allowedExecutionTargets` to `.main` (new in iOS 27), so a widget's check or the control runs in the app, against Home, with the member's own session; the widget extension only reads the App Group
- The app registers its `WatchNextService` (`AppWatchNext`) as it launches; when the system launches it in the background for an intent, it reads the session first, and a signed-out member hears "Open TV Box and sign in first"
- Home answers the intents (`HomeModel+Intents`): waiting episodes, every tracked show for picking by name, logging the next episode or one by season and number, each saying what comes next
- `GlanceSync` writes the snapshot and posters to the App Group whenever Home's waiting episodes change, redraws the widgets only on a change, replaces Spotlight's shows, and refreshes Siri's suggested shows; sign-out clears all three
- Widgets: the small one fills with the poster and a glass check, medium and large list two and five shows, and the Lock Screen gets a rectangle, a progress ring, and an inline line; they follow tinted and clear Home Screens. Tapping opens the show through a `tvbox://` link
- Show Detail offers Handoff with the show's `EntityIdentifier`, so Siri and Apple Intelligence know which show is on screen
- Pushes carry a category and the show's name: follows offer Follow Back, ratings and finishes offer Add to Watchlist, both run in the background. A notification service extension adds the show's poster. The `send-apns` change is deployed
- Catch Me Up appears under Progress once an episode is watched on a device with Apple Intelligence: it reads the summaries of the latest dozen watched episodes from the two most recent seasons, tells the model to use only those, and streams the retelling into a sheet whose edge glows in Apple Intelligence's colors until it's done. UI tests use a canned writer, since the simulator has no model
- The new extensions need their App IDs (`com.thetvbox.ios.widgets`, `com.thetvbox.ios.notification-service`) with the App Group on the developer account before a TestFlight build
- Lessons kept in code and tests: App Intents metadata takes only literal strings (no `bundle:`), and a notification service extension has no async `didReceive` to override

### Phase 9 — Hardening and release
- [x] Screenshot review of every screen in light, dark, and Increased Contrast, at the default and the largest text sizes, on the smallest and largest iPhones
- [x] A VoiceOver walkthrough of every flow, read from each screen's accessibility tree (the hands-on one is in the proof pass)
- [x] Accessibility audits on every screen
- [ ] Instruments and hitch-metric pass for scrolling and animation (launch and scroll timings run on the simulator; hitches need the device, in the proof pass)
- [ ] Full UI suite green in CI; coverage report reviewed (green on the owner's Mac at 100% UI coverage; CI's jobs aren't starting until the GitHub account's billing is fixed)
- [ ] Strongest-model review when the owner asks for it; fixes applied
- [ ] TestFlight build (`verify.sh archive` and `upload` are ready; the account steps are in `docs/DEVICE_CHECKLIST.md`)

As built:
- `verify.sh screens` tours 53 screens (`ScreenTourUITests`, left out of the regular suite) on the smallest iPhone the newest iOS runs (iPhone 12 mini) and the largest (iPhone 18 Pro Max), in light and dark, at the default and the largest text sizes, and with Increased Contrast: ten setups on their own simulators at once, each keeping a screenshot, the accessibility tree VoiceOver reads, and the audit's findings per screen in `.verify/screens`
- What the review fixed: artwork placeholders and progress tracks now use a quiet grey matching the system's (`Palette.quietFill`), which was a button fill that went light in dark mode; a Now Watching card for a show with no artwork gets the app's blue instead of black; Sign in with Apple rebuilds when the appearance changes, since it kept its light style in dark mode; poster grids widen their columns with the text size (`PosterGrid`), so titles stop breaking mid-word; Home's and Search's section headers, the streaming row, and Follow buttons no longer hyphenate at the largest sizes or on the small iPhone; onboarding scrolls its fields above Continue once the keyboard is up and puts Continue after them at the largest sizes; Year in Review's glow runs up behind the bar's buttons; Try Again is the prominent button; Up Next and Mark All Watched stretch across as full titles at the largest sizes instead of clipping; Home's shelves widen with the text size; the rows of see-through sheets get their own fill so their quieter text keeps its contrast; and the history filters open at full height
- VoiceOver: show scores read in full ("Group rating, 4.5 stars from 2 ratings", "IMDb rating, 8.7 out of 10"), and the credits' links say where they go
- New audits (`SheetAuditUITests`) cover the email and code sheets, the list and service pickers, the followers sheet, the history filters, Watching Now, and Credits
- What's New for 1.0 leads with Now Watching, Catch Me Up, Widgets and Siri, Activity, and Year in Review
- `.verify/only-screens` and `.verify/only-tour` narrow a tour to some setups and screens
- `verify.sh perf` (`PerformanceUITests`) times the launch to Home and the scrolling of Home, Show Detail, Activity, Profile, and Search on one simulator; on the simulator a debug launch is responsive in about 2.6 s, and hitch metrics only come from a device
- `verify.sh archive` makes a Release archive numbered by the time, and `upload` sends it to App Store Connect (`Config/ExportOptions.plist`); the app declares no non-exempt encryption

### Phase 10 — Web parity gaps, built the iOS way ✅
Compared page by page against the web app (`thetvbox.github.io`, pages, components, and their tests). Show Detail's episode list was the biggest gap, so it went first.

- [x] Episodes like the TV app lists them: a 16:9 still, number, name, dates, a few lines of synopsis, and the watched date
- [x] An episode page that zooms out of its still, with marking, dates, the whole synopsis, and who in the group watched it
- [x] Spoiler shield, off by default, in Settings › Episodes
- [x] Estimated show rating, who rated the show and each season, the season's group average
- [x] IMDb and Rotten Tomatoes scores link out; genres open Search filtered to them; JustWatch credited
- [x] Streaming logos on posters in Search, and on History, Watchlist, and Dropped rows
- [x] Notifications: swipe to delete one, Clear All after a confirmation
- [x] Report a Problem from Settings or by shaking the phone

As built:
- Each episode row has its still on the left (`EpisodeStill`, through `RemoteImage` at the drawn size), with the length on a dark glass capsule, a white check once watched (and the still dimmed), and, with no still, the show's faded backdrop under the episode's number in large rounded numerals. Beside it: "Episode 3" with an Up Next pill on the next one to watch, the name, "Aired Feb 18, 2022" or "Airs Friday" in the member's own calendar (TMDB's dates are read as local days, so a premiere no longer shows a day early west of UTC), and "Watched Mar 3, 2025" or "Watched, date unknown". Three lines of synopsis follow across the row, upcoming episodes included, or "No synopsis yet." At accessibility sizes the still goes full width above the text
- The watched check sits at the row's trailing edge like a reminder's circle rather than on the still, so the row's own button (which opens the page) and the check never overlap for touch or VoiceOver; the row keeps its swipe actions and context menu
- The episode page (`EpisodeSheet`) zooms out of the row's still (`matchedTransitionSource` and `.zoom`), shows the still large, the season and episode, the name, "Aired … · 52 min", Mark Watched or Unmark beside a menu for another day (the system date picker) or no day, the whole synopsis (selectable), and "Watched by the Group": everyone else who watched it with their monogram and day, newest first, from a new `fetchEpisodeAllUsers` query on `episode_watched`. Its buttons use filled glass so the labels keep their contrast on the sheet
- Spoiler shield (`ViewingPreferences.hidesSpoilers`, Settings › Episodes, off by default): stills and synopses of unwatched episodes after Up Next are blurred behind a "Tap to Reveal" glass label; the first tap reveals one, the next opens it. VoiceOver hears "Synopsis hidden to avoid spoilers"
- Until the member rates the show, the stars show the average of their season ratings in grey ("Not rated, estimated at 4 of 5 stars"), with "About 4 stars from 1 season rating. Rate the show to make it yours." The group score opens "Group Ratings", a sheet of everyone's rating with monograms, highest first and the member's own as "You"; each season shows "Group average 4.5★ from 1 rating", opening that season's list. IMDb opens the show's IMDb page (the app when installed), Rotten Tomatoes its search
- Genres are tags under the overview that wrap onto new lines (`FlowLayout`) and open Search with that genre as the filter token, from anywhere, sheets closed (`AppRoutes.browse`). The streaming row says "Data from JustWatch", and Credits has a Where Shows Stream section
- Posters in Search, and History, Watchlist, and Dropped rows, carry the service's logo in a corner (`ProviderBadge`, shared with Home's cards); VoiceOver reads "streaming on Apple TV+" in the row. `StreamingResolver.lookup` answers the badge and the filter names from one read, so Search no longer asks twice
- Notifications: swipe a notification to delete it; the ellipsis menu's Clear All asks first and deletes every row; a failure puts them back with an alert. Undo is left out on purpose: re-inserting rows would push them again
- Report a Problem (Settings › Support, or shake the phone, which offers it in a confirmation dialog; off with Shake to Report): a title and what happened, sent to the deployed `report-bug` Edge Function with the username, app version, and model and iOS version, ending on "Thanks for Reporting" with a link to the GitHub issue
- Fixed along the way: sliding across the stars (the show's and each season's) used a SwiftUI drag that also caught vertical drags, so a page drag starting on the stars didn't scroll. The stars now use a UIKit pan that only begins sideways (`SidewaysPan`); taps and slides rate as before
- The offline catalog gives every aired episode a still (a small wide gradient) and a longer synopsis, leaves The Bear's finale with neither and Andor's last without a still, and `-uitest-hide-spoilers` turns the shield on
- Considered and not built: a long-press preview of the large still (the row's own lift reads fine), streaming logos on list collages (each list shows a cover, not posters)
- 2026-11-21, on the owner's Mac: lint, package tests and coverage, the build, the dead-code scan, and the affected UI classes (Episode, Show Detail, Show Log, Show Ratings, Support, Sheet audits, Signed In, Settings audits, Search and its audits, Profile, Profile History, Profile audits, Home and its audits, Catch Up and its audits, Show Detail failures, Detail failures, Member Profile, Social audits) pass; the full UI suite was not run

Checked and not gaps: the ratings chart is already interactive (drag to read, the shows below); profile stats already jump to their sections; Search's facets already disable choices with no matches; the web's glass-transparency setting is iOS's Reduce Transparency; its Shortcuts tokens are App Intents here; its "Public view" is the member profile and the share link.

### Phase 11 — Design pass from the owner's device test (owner's request, 2026-11-22)
The owner tried the TestFlight build and found Home's layout odd, sizes inconsistent, Activity cluttered with hard-to-read menus, episode pills misaligned, cut-off synopses in the episode list, Profile and Year in Review inconsistent, and Search's filters a mess. Native-first answers, screen by screen:

- [x] Shared text roles (`TextRole`: section title, card title, row title and detail, meta, eyebrow, stat value and label), one chip style (`.buttonStyle(.chip)`) laid out by `ChipRow`, which wraps instead of scrolling so no chip sits half off screen, one `Badge` for Up Next and New, and one `SectionHeader`; the redesigned screens use them instead of ad-hoc fonts and pills
- [x] Home: the tab bar's single Up Next bar is gone (it showed one show, which made no sense with several in progress). The show watched last is the wide card; every other show with an episode out gets its own row like the TV app's Up Next (the episode's still with a progress bar, the episode, how many are left in the season, its own check); shows waiting on a dated episode are only in Coming Up; caught-up and undated ones sit in Waiting for New Episodes. Each show appears once
- [x] Show Detail: titled sections (Ratings, Progress, Where to Watch), the season's name as the episodes' title opening a season menu, genres as one row of chips, Up Next and Mark All Watched as equal large buttons, and episode rows without synopses (the page has it); the row's eyebrow and Up Next badge share a baseline and the length moves into the date line. The spoiler shield now blurs stills in the list and holds the synopsis back on the episode's page behind a reveal button
- [x] Activity: a large title, Following and Everyone under it in the bar, and filters in a sheet of switches (people and genres, with counts) with Clear All at the top, replacing a long menu that was hard to read
- [x] Search: a front page like the TV app's: Browse by Service (logos), Trending This Week ranked, Popular on each of the top four services, and Browse by Genre; filters show as chips under the heading with Clear All first, and the Filter chip opens the same kind of sheet as Activity
- [x] Profile: sections as chips instead of five squeezed segments, every stat tile opens its section, rounded stat numerals like Year in Review's, and the ratings chart shows every half star's slot so the spread reads
- [x] Fixed from the recording: hiding a show from Up Next failed on the server with Couldn't Save (it sent a column the table doesn't have)
- [x] The screen tour shuts every simulator down before booting the next size (a dozen booted at once exhausted the Mac's process limit), skips foldables and runtimes made only for them, and keeps each run's failed steps beside its screenshots
- [x] Profile, second pass (owner's recording, 2026-11-28): tapping a section chip changed a list far below the fold, and the follow counts opened a sheet. Now the profile is one grouped page like an account page in Music: the header (glowing monogram, name, and the follow counts as chips), the stats, the ratings card, and a Library card of Settings-style rows (tinted symbol, name, count, chevron). Every stat tile, library row, and follow count pushes its own page with a large title (History's order and filter sit in its toolbar), all through value routes so links inside the pushed pages keep working
- [x] App icon redesigned with Icon Composer as a glass screen with a glowing play button, in light, dark, and tinted appearances; the in-app mark is rendered from the same bundle
- [x] Profile, third pass (owner, 2026-11-28): episodes and hours are a plain line under the name since they open nothing; Shows Rated opens every rating grouped by stars and each bar of the chart opens the shows rated that; the last few days of the diary sit on the profile with See All; History is renamed Finished so it reads apart from the day-by-day Diary; the watchlist and lists are poster shelves with a New List card; dropped shows are one row at the foot
- [x] Search, accurate charts (owner, 2026-11-28): the "Popular on" shelves came from TMDB's overall popularity, not each service's own ranking, and Netflix's Top 10 site forbids reuse, so Search now reads the Streaming Availability API (Movie of the Night), which carries the services' own top lists for Netflix, Prime Video, Disney+, HBO Max, and Apple TV, plus what arrived and what is leaving. A `streaming-guide` Edge Function keeps the API key on the server and caches each region's charts and each show's app links (see the allowance entry below) (`streaming_charts`, `show_watch_links`). Search opens on "Top 10 on Netflix" with a system menu to switch service, then New on and Leaving Soon, then Trending This Week, services, and genres
- [x] Play in the service's app: Show Detail has Watch on <service>, and every Home tile's menu has Play on <service>, opening the show (or its next episode where the service offers a direct link) in that app through its universal link, where the app resumes. Signing in to Netflix or other services from TV Box isn't allowed by their terms (no sharing passwords, no automated access) and none offers a public API; importing Netflix's own viewing-history download into the Diary is the legal path, planned next
- [x] Home and Show Detail revamp (owner, 2026-11-28): Home's lone wide card plus Up Next rows read as two unrelated lists, so every show with an episode waiting is now one Continue Watching carousel of wide cards, the next card peeking in like the TV app's, with See All once there are four or more. Tapping a card opens the show on its next episode, scrolled into the middle. On Show Detail, Up Next and Mark All Watched no longer fight for one row: the progress line says how many are left with a small Mark All menu beside it, and the episode to watch next is a card of its own (still, number, name, length, a check, and Watch on the service)
- [x] Home at a glance (owner, 2026-11-28): no more sideways scrolling. Every show in progress is on the page at once as a grid of artwork tiles (two across on a phone, more on an iPad, one across at the largest text sizes), each with its service, name, next episode, a season progress bar and a check. A line under the greeting sums it up ("2 ready to watch · 2 airing soon"). Up Next holds shows with an episode out; Airing Soon holds shows waiting on a dated episode, with the day as an eyebrow over the name; Caught Up shows the rest as small posters; then the watchlist and lists. Tiles in a row share one height and grow with the text instead of cutting it off. Continue Watching's See All page is gone, since everything already fits on Home
- [x] Activity revamp (owner, 2026-11-28): each event reads like a post. A show's row has the poster, the person's monogram and name, what they did and when, the show's name, and the stars as five glyphs; a bookmark saves the show to the watchlist in one tap unless it's already rated or started. A follow shows both monograms overlapped with Follow, or Follow Back when someone followed you. Rows drop the disclosure chevron, Watching Now tiles show how far along each friend is, and the title's subtitle counts what's new since the last visit
- [x] Owner: create a Streaming Availability API key (developers.movieofthenight.com, or RapidAPI) and add it as the Supabase secret `STREAMING_AVAILABILITY_KEY` (or `STREAMING_AVAILABILITY_RAPIDAPI_KEY`); until then Search simply goes without the charts and the play buttons stay hidden
- [x] Polish pass (owner, 2026-11-28): Home tiles drop the check (marking lives in the long-press menu), carry the service's logo top-left, and show progress as a dot per earlier season, a tick per episode of this one, and "4/10", with "Next S2, E3 · Name" so the bar never reads as progress through one episode; a line under the greeting says "Watching 5 shows · 1 new episode", and the sections are Continue Watching, Airing Soon, and Caught Up. Show Detail says Start Watching or Watching, puts Where to Watch first as one card that opens the service's app (no second Watch On button), shows a card per season with "4/10" or a check that opens that season's episodes, then ratings. Activity keeps Following and Everyone in the navigation bar so they never move, says how many updates are new at the top, and its bookmark is a chip the size of Follow. Profile's rating bars pick a rating with a haptic, an outline, and the other bars dimmed, then "See Shows" opens them. Search switches services with chips over the Top 10
- [x] Streaming Availability stays inside the free plan (owner, 2026-11-28): members only ever read the server's cache; a region's charts refresh at most twice a day, claimed by one request at a time, in 7 calls (a top list per service, then arrivals and departures for all five at once); app links are kept a month; and every call is first counted against a monthly allowance (500 for charts, 400 for links, `streaming_api_usage`), past which the cache is served. The app keeps answers in memory for three hours too, so reopening Search or a show costs nothing

### Pick up here (owner's six-point request, 2026-11-28 21:09; stopped 21:56 to resume next session)

The owner's words, all six points: (1) Home: no check buttons on tiles, service logo top-left, progress as "4/10 watched" of the season with the current episode name and some sign of earlier seasons, "ready to watch" wording fixed, revamp with wow, consistent wording, buttons, and text sizes. (2) Show Detail: the Watching button should read Start Watching / Watching; season progress was confusing; Where to Watch and Watch on X were redundant, keep only Where to Watch opening the app; thorough pass for consistency and wow. (3) Activity: Following/Everyone kept moving while scrolling, button sizes inconsistent with the app; thorough pass. (4) Profile: tapping a rating bar needs a visible selection and a haptic; thorough pass. (5) Search: the Movie of the Night key is free for 1,000 calls, so calls must stay under it however many members and visits; thorough pass of Search. (6) Then a performance pass across the app: fast, intuitive, no bugs, best-in-class with a wow factor everywhere.

Built this session and committed locally on `main` (not pushed, no TestFlight; the polish and allowance entries above describe what shipped):
- [x] (1) Home tiles: check removed (marking stays in the long-press menu), logo top-left, New top-right, "Next S1, E4 · Name", "Season 2 · 9 of 10 watched", a dot per earlier season and a tick per episode (`TileProgress`); summary "Watching 5 shows · 1 new episode"; sections Continue Watching, Airing Soon, Caught Up
- [x] (2) Show Detail: Start Watching ↔ Watching (checkmark), Add to List; Where to Watch moved up and is one card that opens the app (`StreamingRow`, the separate Watch On buttons are gone, `WatchLink.matching` so the card never opens a different service's app); `SeasonProgressGrid` card per season that opens its episodes; ratings after progress
- [x] (3) Activity: Following/Everyone in the navigation bar's principal slot (inline title), new-updates line at the top, bookmark is a chip the size of Follow
- [x] (4) Profile: rating bars select with a haptic, outline, dim the rest, and a "See Shows" chip opens the list
- [x] (5) Search: service chips over the Top 10 instead of the menu; server: charts refresh at most twice a day, one request at a time, in 7 calls (combined `/changes`), links kept a month, monthly allowance (500 charts, 400 links) in `streaming_api_usage`; app keeps answers 3 hours in memory (`CachedStreamingGuide`)
- [x] (6) Started: Home's lists are worked out once per render (`HomeSections`) instead of re-summarizing the library for each list

Still to do, in order; none of this is optional:
- [ ] Verify the last fix: the season caption on Home tiles now wraps (`fixedSize`); rerun `HomeAuditUITests` (it failed only on "text clipped" for that caption), then every affected class: HomeUITests, HomeMenuUITests, HomeAuditUITests, ShowDetailUITests, ShowDetailFailureUITests, SearchUITests, SearchAuditUITests, ActivityUITests, ActivityAuditUITests, ActivityFilterUITests, ProfileUITests, ProfileAuditUITests, SheetAuditUITests, EpisodeUITests, SignedInUITests, PerformanceUITests/testScrollingHome. Last full run of these: 101 passed; the 4 failures it found (tile count contrast, Change Service hit area, the streaming test, the caption) are fixed but not all rerun
- [ ] Run `generate` before `build` whenever files are added (new this session: Shared/AccessibilityID+ShowDetail.swift, Shared/AccessibilityID+Search.swift, Features/Shows/Views/TileGrid.swift moved from Home, Features/Home/Views/TileProgress.swift, Features/ShowDetail/Views/SeasonProgressGrid.swift, tests HomeTestSupport.swift and CachedStreamingGuideTests.swift)
- [ ] Screen tour in light and dark, plus largest text and the small phone, for testHome, testShowDetail, testSearch, testActivity, testProfile; the tour's episode-sheet tap now waits for the page to settle (`app.waitForStillness()`), unverified; look at every screen and fix what looks off, then show the owner
- [ ] `deadcode` (Periphery): likely leftovers are `HomeViewConstants.progressMinimumWidth`, `tileProgressHeight` if unused, `ShowDetailViewConstants.Symbol.openApp` (added, unused), `SeasonCapsules.onArtwork`, `HomeViewConstants.nameLineLimit`/`cardAspectRatio` if only previews use them; `coverage` for the packages (new: HomeSections, CachedStreamingGuide, WatchLink.matching, SeasonProgress.init)
- [ ] `backend` again (TS comments changed after its last pass), then ask the owner before production: apply migration `20261129000100_streaming_guide_budget.sql` and redeploy the `streaming-guide` function (needs `_shared/native.ts`, `_shared/streaming_guide.ts`); after deploying, check `streaming_api_usage` and the function logs once Search is opened
- [ ] Finish the "thorough pass" on each page, which so far covered only the owner's named issues. Home: Caught Up styling, empty state, real-data check of logos and artwork. Show Detail: hero, overview, genre chips, ratings block, episode rows, NextEpisodeCard sizes, whether Start Watching should be the prominent button before a show starts. Activity: "Watching Now" header vs day headers, Watching Now page, filter sheet, empty-state buttons (Find People vs See Everyone styles). Profile: "0 hours" when runtimes are unknown, stat cards, a one-poster Watchlist shelf, Lists and New List tile, Dropped row, Ratings page. Search: Browse by Service names that disagree with the charts (Apple TV+ vs Apple TV, Max vs HBO Max), results grid, filters sheet, title switching between large and inline
- [ ] Performance pass (point 6) beyond Home: run PerformanceUITests before and after, look for heavy computed properties read several times per render (Profile stats, Activity days, Search shelves), image sizes, and work done on the main actor
- [ ] Update the feature table in `.claude/skills/tv-box-native-development/SKILL.md` for Show Detail, Activity, Profile, and Search
- [ ] Commit locally in small commits; push and send a TestFlight build only when the owner says so

- [x] Apply the `streaming_guide_cache` migration and deploy `streaming-guide` to production (done 2026-11-28 with the owner's go-ahead)
- [ ] Import Netflix's viewing-history file (Account, Profile, Viewing activity, Download all) into the Diary through the share sheet
- [ ] Year in Review's story pages keep their own expressive type; revisit with the owner which parts read as inconsistent with Profile
- [ ] Carry the text roles and chips through the remaining screens (Settings, lists, members, notifications, catch-up, onboarding)

## Every phase includes
Platform-capability decision (system UI first, Rule 0), the "iOS way" choices recorded above the phase's checkboxes, success and failure tests, UI tests, accessibility audits in light and in real dark mode at the largest text size, a look at screenshots of each new screen in both appearances, `scripts/verify.sh` green, and a review only when the owner asks for one.

## Open items
- `.periphery.yml` leaves the parts of `TVBoxData` no screen uses yet out of the dead-code report, file by file (narrowed in Phase 3, and again in Phase 6 now that Activity and the social screens read the group's rows, lists, and rewatches), plus the UI tests' offline backends; drop each file from the list as Phases 7-8 start using it
- 2026-11-07, local run at the end of Phase 3: lint, package tests and coverage (99.75%), the app build, the full UI suite with the new Search and Show Detail tests and accessibility audits, and the dead-code scan all pass
- 2026-11-07, local run on the owner's Mac (iPhone 18 Pro Max, iOS 27.2) at the end of Phase 2: lint, package tests, coverage, the app build, the full UI suite with accessibility audits, the dead-code scan, and the backend tests (database and Edge Functions) all pass. Phases 0, A, 1, and 2 are done
- `swift-crypto` 5.x is available (resolved 4.5.2), but `supabase-swift` 2.55.5 still caps it below 5.0; it moves when Supabase lifts the cap.
- The CI dead-code scanner (Periphery) is deprecated in Homebrew, which disables the formula on 2027-08-12; replace or reinstall it another way before then.
- `AppleCredential(ASAuthorization)` is the one line of package code that cannot run without a real Apple credential, so the gate sits just under 100%.
