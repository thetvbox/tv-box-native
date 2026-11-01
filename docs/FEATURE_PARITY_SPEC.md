# TV Box — Native iOS Feature Parity Specification

> **Note (2026-10-31):** the React Native/Expo app was retired and its `mobile/` folder deleted from the web repo. Every `mobile/...` path below still exists in that repo's git history at commit `85c0375` (`git show 85c0375:mobile/<path>`). This file moved here from `tv-box/mobile/ios-native-NEW/`.

**Purpose of this document:** source-of-truth for scoping a brand-new native iOS app (SwiftUI, targeting iOS 26/27 "Liquid Glass") that replicates every feature of the TV Box web app, informed by the already-shipping React Native/Expo app's lessons and divergences.

**Sources inspected:**
- Web app: `/Users/ravipati/Documents/GitHub/tv-box/src/` (Vite + React + TypeScript + Tailwind + framer-motion, `HashRouter`, deployed to GitHub Pages at `thetvbox.github.io`)
- Backend: `/Users/ravipati/Documents/GitHub/tv-box/supabase/schema.sql` + `/Users/ravipati/Documents/GitHub/tv-box/supabase/functions/*` (Supabase Postgres + Edge Functions)
- Existing RN/Expo app: `/Users/ravipati/Documents/GitHub/tv-box/mobile/src/`, `/Users/ravipati/Documents/GitHub/tv-box/mobile/ios/`, `/Users/ravipati/Documents/GitHub/tv-box/mobile/modules/`

---

## 1. App Overview / Purpose

TV Box is a **personal, invite-only TV-show tracking app for a small friend group** — not a public consumer product. A signed-in user can:

- Search TV shows (TMDB-backed) and track watch progress episode-by-episode and season-by-season.
- Rate shows and individual seasons (half-star granularity, 0.5–5.0).
- Maintain a Watchlist, custom named Lists, and a "Dropped" shelf, independent of raw watch progress.
- See a social feed of what everyone in the group is watching/rating/finishing, follow specific members, and compare taste (rating overlap %) with another member.
- Get an annual "Year in Review" recap (Spotify-Wrapped-style stats).
- See "where to watch" (streaming provider) info per show, with group-curated manual overrides when TMDB/JustWatch data is wrong.
- Automate watch-logging via iOS Shortcuts/Siri (personal access tokens hitting a webhook today; should become native App Intents).
- Get push notifications for new followers, friends' ratings, and friends finishing a show.

There is **no local `shows` table** — TMDB is the live source of truth for show/episode/season metadata and artwork; every user-scoped Supabase row snapshots `show_name`/`show_poster_path` at write time so history renders without a live TMDB round-trip. OMDb supplies IMDb/Rotten Tomatoes ratings; TVmaze supplies "corrected" episode air dates (TMDB's own air dates are often wrong for next-episode prediction).

**Auth model is the single biggest divergence to resolve before building:** the web app has **no Supabase Auth at all** — it's a hand-rolled WebAuthn/passkey system with a `localStorage`-stored session blob. The existing RN app, by contrast, uses **real Supabase Auth with email OTP** plus a separate profile-completion ("account setup") step and a post-login biometric (Face ID) app-lock. The new SwiftUI app should decide explicitly which model to adopt (see §3.1 and §4).

---

## 2. Feature / Screen Inventory

Route syntax below is the web app's `HashRouter` path (from `src/lib/routes.ts`); the RN app implements the same screens via Expo Router file-based routes (noted per screen). TMDB/OMDb/TVmaze calls and Supabase tables are cited by exact name throughout.

### 2.1 Login — `/login`

**Purpose:** Authenticate and, for new users, create an account.

**User actions (web, passkey model):**
- Enter email → submit.
- If server says the email is new: pick a username → submit.
- "Sign in with passkey" (existing user) or "Set up passkey" (new/bootstrap) — triggers the WebAuthn ceremony.
- "← Use a different email" to restart.

**Data:**
- `fetchAuthenticationOptions(email)` → Edge Function `webauthn-authentication-options`, returns one of `ready` (existing passkey) / `no_user` (brand-new email) / `no_credentials` (a `users` row exists — e.g. seeded by an admin — but no passkey registered yet).
- New user: `AuthContext.register(email, username)` inserts directly into `public.users` (Supabase anon key, RLS permits insert); Postgres unique-violation `23505` is caught and mapped to "username taken" / "email exists".
- `fetchRegistrationOptions(userId)` → `webauthn-registration-options`; then the browser's `@simplewebauthn/browser` runs `startRegistration()`/`startAuthentication()`, verified server-side via `webauthn-registration-verify` / `webauthn-authentication-verify`.
- On success, `signIn(user)` writes the full `AppUser` JSON into `localStorage['tvbox_user']` — **no JWT, no refresh token, no expiry**; the session only ends when `signOut()` runs (`localStorage.removeItem('tvbox_user')`).
- Backing tables: `users`, `webauthn_credentials` (RLS enabled, no policies — service-role/Edge-Function only), `webauthn_challenges` (same, 5-minute TTL single-use challenges).

**Edge cases:** blocks entirely with an error card if `!browserSupportsWebAuthn()`; distinguishes a user-cancelled WebAuthn prompt (`PasskeyCancelledError`, shown as a neutral dismissible notice) from a real failure; shows a config-warning banner if Supabase env vars are missing.

**Visual/UX:** animated step-swap card (email → username → bootstrap), `AnimatePresence mode="wait"`, auto-focus first field on desktop.

**RN divergence (important):** the RN app's `LoginScreen` does **not** use passkeys — it uses Supabase Auth's **email OTP** (`signInWithOtp`/`verifyOtp`), and a shared `AuthHero` component (logo badge + animated glow + tagline) sits above the form on both Login and Account Setup. See §4 for the RN auth-hero/account-setup bugs and fixes worth learning from.

**Native translation note:** if adopting passkeys, use `ASAuthorizationPlatformPublicKeyCredentialProvider` against the same 4 Edge Functions. If adopting Supabase Auth + OTP (RN's approach, arguably simpler and more "native-idiomatic" since Supabase's Swift SDK has first-class OTP support), reuse RN's account-resolution state machine (see §2.17 / §4) rather than reinventing it.

### 2.2 Home — `/home`

**Purpose:** Personal dashboard — "what am I watching right now and what's next."

**Actions:** tap a Now-Watching tile → navigates to Show Detail with a "jump to progress" flag that auto-scrolls to the next/last-watched episode; "See all" / "Manage" links into Profile's tabs; empty-state links to Search / Members.

**Data read (all parallelized):**
- `fetchRecentShowRatings`, `fetchRecentWatched`, `fetchStartedForUser` (`show_started`), `fetchDismissedForUser` (`show_watching_dismissed`), `fetchDroppedForUser` (`show_dropped`), `fetchWatchlist`, `fetchListsForUser`.
- Derives "Now Watching" via `summarizeShowActivity()` + `nowWatching()` (`src/lib/showActivity.ts`) — **there is no DB column for "in progress"; it's computed client-side** from ratings + watched + started, minus dismissed/dropped.
- Second-stage enrichment: `fetchSeasonBreakdowns(showIds)` + `fetchNextEpisode(showId, seasonNum)` (TMDB season/episode data + TVmaze corrected air dates) to render per-show season progress bars and "new episode" banners.
- `useStreamingPlatforms(watchingIds)` → TMDB watch-providers + `show_streaming_overrides` table, cached.

**Writes:** none — read-only dashboard.

**Sync behavior:** two-stage loading (base data, then enrichment) with a distinct skeleton state for the enrichment phase.

**Visual:** poster-tile grid, multi-segment `SeasonProgressBar` (Instagram-story-style capsule row, one capsule per season), `StreamingBadge` corner logo, time-of-day-aware greeting, staggered tile entrance.

**RN equivalent:** Home tab (`(tabs)/index.tsx`); additionally pushes the current "now watching" show + season progress into the **NextEpisodeWidget** home-screen widget (see §3.3) via `nextEpisodeWidget.updateSnapshot(...)` whenever it changes.

### 2.3 Activity — `/activity`

**Purpose:** Group social feed — "Now Watching" grid for friends + a day-grouped "who did what" feed, scoped to Following or Everyone.

**Actions:** Following/Everyone segmented toggle (auto-defaults to Everyone once if the user follows nobody, but won't fight a manual choice afterward); "Filters" → bottom sheet with person-chips (live counts) and genre-chips (Now-Watching only, multi-select); "Show all N / Show less" on the watching grid; empty-state CTAs.

**Data read:** `fetchRecentShowRatingsAllUsers`, `fetchRecentWatchedAllUsers`, `fetchRecentSeasonRatingsAllUsers`, `fetchStartedAllUsers`, `fetchDismissedAllUsers`, `fetchDroppedAllUsers` (each server-joins `users(username)` and paginates past PostgREST's 1000-row cap via `fetchPaginated`), `fetchAllUsers`, `fetchAllFollows`, `fetchFollowingIds`. Feed assembled via `buildGroupActivity` / `buildFollowActivity` / `mergeActivityFeed` / `buildFriendsWatching` (`src/lib/showActivity.ts`). Now-Watching tiles' genres are enriched via `getShowDetailsBulk` (TMDB, cached).

**Writes:** none.

**Notable:** filter selections auto-prune when a person/genre falls out of scope; this screen (plus Members) is the clearest place where **the "whole group" is fetched unpaginated** — an explicit product assumption of a small friend group, not built to scale to a public user base.

**Visual:** day-grouped rows (`groupByDay`), `ActivityRow`/`FollowActivityRow`, friend-watching tiles (poster + avatar + handle), skeleton rows, off-screen render-skip perf hint.

**RN equivalent:** Activity tab, same filter-sheet pattern (native form sheet).

### 2.4 Search — `/search`

**Purpose:** Find a show to track, with trending fallback and platform/genre filters.

**Actions:** live-typed search (350 ms debounce, race-guarded by request id); "Filters" → sheet with Platform + Genre chip groups (live, co-dependent counts — selecting one facet recomputes the *other* facet's counts, never its own); tap a result → Show Detail.

**Data read:** `searchShows(query)` (TMDB `GET /search/tv`), `getTrendingShows()` (TMDB `GET /trending/tv/week`, session-cached), `getTvGenres()` (TMDB `GET /genre/tv/list`, session-cached); `useStreamingPlatforms` resolves a badge per result. Filtering/faceting logic entirely client-side (`src/lib/searchFilters.ts`).

**Writes:** none here (adding to Watchlist/Lists happens on Show Detail).

**Visual:** grid transitions (`AnimatePresence mode="popLayout"`), skeleton grid while loading, distinct empty states for "no results for query" vs "no results after filtering".

**RN equivalent:** Search tab with a **native `headerSearchBarOptions`** search field, and filters presented as a dedicated **native form-sheet route** (`search-filters`, rendered with `GlassView`) rather than an in-page sheet — worth adopting directly in SwiftUI via `.sheet` + `.searchable`.

### 2.5 Show Detail — `/show/:id`

**Purpose:** The app's largest, most complex screen — backdrop hero, rating, quick actions, overall progress, streaming info, season tabs + episode list.

**Composition (components):** `ShowDetailHero` (poster/title/meta, `RatingSummary`, `EstimatedShowRating`, `ExternalRatings`), `ShowDetailQuickActions` (Now Watching / Drop / Watchlist / Add-to-list toggle pills), `ShowDetailProgress` (overall multi-season progress bar, "mark it all watched" via `DateMarkControl`, rewatch logging via `RewatchLogControl` once finished), `ShowDetailStreaming` ("where to watch" + manual override picker), `ShowDetailSeasons` (season tabs, per-season rating, episode list).

**Actions (all handlers live in the `useShowDetail` hook, composed from 8 sub-hooks under `src/hooks/showDetail/`):**
- Rate show / rate season (half-star `StarRating`, supports tap or drag-to-sweep).
- Toggle Now Watching (only if `canTrackNowWatching`) / Toggle Dropped (only if `canDropShow`) / Toggle Watchlist.
- Add/remove to one or more custom Lists via a multi-select picker (can create a new list inline).
- Mark a single episode watched, or "watched on a specific date" (with an "I don't know the date" fallback).
- "Mark all watched" / "Mark season watched" bulk backfill, with optional unknown-date, and an undo snapshot.
- Log a rewatch / delete a rewatch (only once the show is finished).
- Manually pick a streaming provider override, or clear it back to the computed default.
- Switch season tabs; auto-scroll to next-up episode on a "jump to progress" deep link from Home.

**Data read (parallelized):** `getShowDetail(showId)` (TMDB, incl. `external_ids.imdb_id`, cached), `fetchWatchedForShow`, `fetchAllShowRatings` (joined), `fetchAllSeasonRatingsForShow` (joined), `fetchWatchlistItem`, `fetchRewatchesForShow`, `fetchListMembershipForShow`, `fetchStartedItem`, `fetchDismissedItem`, `fetchDroppedItem`; per season switch, `getSeasonDetail(showId, season)` (TMDB); `getWatchProviders(showId)` (TMDB/JustWatch) + `fetchStreamingOverride(showId)`; `getExternalRatings(imdbId)` (OMDb — IMDb rating + Rotten Tomatoes %, cached by imdb id); `getCorrectedAirDates(imdbId)` (TVmaze, cross-referenced via IMDb id — corrects TMDB's often-wrong air dates for "next episode" prediction).

**Data write:** `upsertShowRating` / `upsertSeasonRating` (`show_ratings` / `season_ratings`, upsert on `(user_id, show_id[, season_number])`); `markWatched` / `bulkMarkWatched` / `unmarkWatched` / `bulkUnmarkWatched` (`episode_watched`, upsert on `(user_id, show_id, season_number, episode_number)`); `addToWatchlist` / `removeFromWatchlist` (`watchlist`); `startShow` (`show_started`) / `dismissShow`+`undismissShow` (`show_watching_dismissed`) / `dropShow`+`undropShow` (`show_dropped`); `addShowToList` / `removeShowFromList` / `createList` (`show_lists` / `show_list_items`); `logRewatch` / `deleteRewatch` / `restoreRewatch` (`show_rewatches`, **plain insert, no upsert** — duplicates are intentional); `setStreamingOverride` / `clearStreamingOverride` (`show_streaming_overrides`, upsert on `show_id`).

**Sync/state behavior worth preserving exactly:**
- An `onProgress` side effect automatically clears "dismissed"/"dropped"/"removed from watchlist" state whenever real progress happens (e.g., marking an episode watched un-dismisses and un-drops the show and removes it from the Watchlist) — mirrors "resuming."
- TMDB/OMDb/TVmaze responses are cached in module-level in-memory `Map`s for the session only (no TTL, no persistence); the one explicit invalidation is `invalidatePlatformCache(showId)` after a streaming-override change.
- Episode rows are memoized so toggling one doesn't re-render the whole season.

**Visual:** backdrop bleeds under a floating back button; hero overlaps the backdrop with a negative margin + poster shadow; line-clamped (2-line) episode synopses with a measured "Show more/less"; bottom toast confirmations with inline Undo; expand-in-place "trigger → form" controls for date-marking and rewatch-logging.

**RN equivalent:** `show/[id]` stack route — functionally identical; same `useShowDetail`-style logic is expected to be re-implemented natively.

### 2.6 Profile (own) — `/profile`

**Purpose:** Self-profile — identity, theme/appearance settings, full activity breakdown, account-level actions.

**Actions:**
- Theme (Dark/Light) and Glass-transparency (System/Reduced/Full) toggles.
- "More" menu → Year in Review (`/recap`), Public view (`/u/:username`), "Shortcuts & Siri" panel, "Push Notifications" panel, Sign out.
- "TV Box vX · What's new" → Changelog panel; "Credits & privacy" → Credits panel.
- `ProfileActivity` tabs: **Diary** (day-grouped ratings+watched+rewatches), **History** (finished shows, sortable), **Watchlist** (remove w/ undo), **Dropped** (resume w/ undo), **Lists** (create new inline).
- Stat cards: Shows rated, Finished (→ History tab), Episodes watched (→ Diary tab), Hours watched; a rating-distribution histogram (tap a populated bucket to see the shows in it).
- Follow/follower counts open a followers/following modal list.

**Data read:** `fetchRecentShowRatings`, `fetchRecentDatedWatched`, `fetchShowWatchSummary` / `fetchUndatedShowWatchSummary` (read from Postgres **views** `episode_watched_show_summary` / `episode_watched_undated_summary` — pre-aggregated server-side rollups, not raw `episode_watched` rows), `fetchRecentRewatches`, `fetchWatchlist`, `fetchDroppedForUser`, `fetchListsForUser`, `fetchFollowCounts`, `isFollowingUser`.

**Writes:** watchlist/dropped undo toggles, `createList`, `followUser`/`unfollowUser` (optimistic, rollback-on-error, undo-toast-on-unfollow).

**Sub-flows:**
- **Push Notifications panel** — permission request → `subscribeToPush`/`unsubscribeFromPush`, writes/deletes `push_subscriptions` rows (web/VAPID model — see §3.3).
- **Shortcuts & Siri panel** — manage Personal Access Tokens (`personal_access_tokens` table) used by iOS Shortcuts automations to POST to the `log-episode-watched` Edge Function. **This is the single clearest "replace with real native capability" item** — see §2.17 and §4.

**RN equivalent:** Profile tab; "More" menu items match 1:1 except appearance (RN follows the OS theme automatically rather than exposing a toggle — see §4 divergence) and the Siri panel (RN already has real App Intents behind the same token UI, see §2.17).

### 2.7 Members — `/members`

**Purpose:** Directory of every user in the group, with follow management.

**Actions:** username search (synced to the URL query string); Follow/Unfollow per row.

**Data read:** `fetchAllUsers`, `fetchFollowingIds(me.id)`, `fetchFollowerIds(me.id)` (for "Follows you" badges) — unpaginated, whole table.

**Writes:** `followUser`/`unfollowUser` (optimistic, rollback, undo toast).

**Visual:** per-row skeletons, "You" badge for self, "Follows you ·" prefix, staggered row entrance.

**RN equivalent:** Members tab with a **native search bar** (`headerSearchBarOptions`).

### 2.8 Public Profile — `/u/:username`

**Purpose:** View another member's (or your own public-facing) profile.

**Actions:** Share (native share sheet / clipboard fallback); "Compare ratings" (if not viewing self) → Compare screen; "Edit / sign out" (if viewing self) → Profile; Follow/Unfollow.

**Data:** `fetchUserByUsername(username)` then the same `ProfileActivity` reads as §2.6 for that user. Same writes as Profile for follow actions.

**Error state:** "No one found with username …" empty message.

**RN equivalent:** `u/[username]/index`.

### 2.9 Show Diary (per-user, per-show) — `/u/:username/shows/:showId`

**Purpose:** One user's history for one specific show — rating, watched-episode list, rewatch log.

**Actions:** "Open show page →" link; back to that user's profile.

**Data read (pure read view, no writes):** `fetchUserByUsername`, then `fetchShowRating`, `fetchWatchedForUserAndShow` (paginated, newest-first), `fetchRewatchesForShow`.

**Visual:** renders each entry as `S{season}·E{episode} — {name}` with relative date, or "Watched a while ago" for undated entries.

**RN equivalent:** `u/[username]/shows/[showId]`.

### 2.10 Compare — `/compare/:username`

**Purpose:** Taste-match comparison between you and another member.

**Data read:** `fetchUserByUsername`, then `fetchRecentShowRatings` for both users (up to 50,000 rows each — `LARGE_ACTIVITY_FETCH_LIMIT`).

**Logic (entirely client-side, no server computation):** join on `show_id`; `diff = |mine − theirs|` per shared show; `matchPercent = round(avg(1 − min(diff / 4.5, 1)) × 100)` (rating scale 0–5 in 0.5 steps, so max possible diff is 4.5).

**Writes:** none. **Edge cases:** blocks comparing with yourself; "No overlap yet" empty state.

**Visual:** two stat cards (match %, shows in common), side-by-side rating rows with poster thumbnails, biggest-difference-first sort.

**RN equivalent:** `compare/[username]`.

### 2.11 List Detail — `/u/:username/lists/:listId`

**Purpose:** View one custom show list; owner can manage it.

**Actions:** Remove a show (owner only, undo toast); Delete the entire list (owner only, inline swap-to-confirm rather than a separate modal); Share.

**Data read:** `fetchUserByUsername`, `fetchList(listId)`, `fetchListItems(listId)`; access check that `list.user_id === profile.id`, else treated as not-found.

**Writes:** `removeShowFromList` / `addShowToList` (undo), `deleteList` → navigates back to the owner's profile on the Lists tab.

**RN equivalent:** `u/[username]/lists/[listId]`.

### 2.12 Recap ("Year in Review") — `/recap`

**Purpose:** Annual personal stats, Spotify-Wrapped-style.

**Actions:** Year-pill switcher (only shown if the user has more than one year of data).

**Data read:** `fetchRecentShowRatings`, `fetchRecentWatched`, `fetchRecentRewatches` (all at the 50,000-row cap). All computation client-side (`src/lib/recap.ts`): `showsFinished`, `episodesWatched`, `hoursWatched` (`round(sum(runtime_minutes)/60)`), `ratingsGiven`, `avgRating`, `rewatches`, `mostActiveMonth`, `topRated` (highest-rated show that year).

**Writes:** none.

**RN equivalent:** `recap`.

### 2.13 Privacy Policy — `/privacy`

**Purpose:** Static, public, **ungated** policy page — reachable without sign-in or the site passcode gate (required for App Store/TestFlight review). Lists data collected (account info, activity, optional push token / Siri personal-access-token) and third parties used (Supabase, TMDB/OMDb/TVmaze, push relay, optionally Sign in with Apple). No reads/writes.

**RN equivalent:** no in-app screen — RN only links out to the hosted web page from its Credits sheet. **This is a gap**: the new iOS app should either embed the policy natively or keep linking out, but App Store review requires it be reachable without requiring sign-in either way.

### 2.14 Site Passcode Gate (web-only concept, pre-login)

Not a route — a full-app wrapper shown before Login when `VITE_SITE_PASSCODE` is configured. A 6-digit numeric code, checked client-side against a build-time env var (not a real secret — just a casual deterrent to keep the public GitHub Pages URL semi-private), persisted in `localStorage['tvbox_gate_ok']` once passed, forever. **Has no RN/native equivalent** and arguably shouldn't — a native app isn't sitting on a public URL. Document only as "not needed natively" (see §4).

### 2.15 Notifications Bell (header component, not a route)

**Purpose:** In-app notification indicator + list, backing the OS app badge.

**Data:** polls `fetchUnseenNotificationCount(userId)` every 60 seconds (`NOTIFICATIONS_POLL_MS`), paused while the tab is hidden, with an immediate catch-up refresh on regaining focus/visibility; guards against stale responses via a generation counter. **No Supabase Realtime is used anywhere in the app** (confirmed zero `.channel(`/`postgres_changes` usage) — this is pure polling. Feeds `useAppBadge(unseenCount)` (wraps the Badging API: sets/clears `navigator.setAppBadge`).

Notification types: `follow`, `show_rated`, `show_finished` — all fanned out server-side by Postgres triggers (see §3.4).

**Native translation:** a background-refresh/foreground-poll timer (e.g. `Task` + `Timer`, or a lightweight BGAppRefreshTask) hitting the same count query, or — better — a real APNs silent-push-triggered badge update, which the server side already supports (see §3.3).

### 2.16 Push Notifications onboarding (modal, app-shell level)

Shown once automatically after first sign-in if the user hasn't been asked (`shouldOfferPushOnboarding()` — checks a one-time "seen" flag, browser support, `Notification.permission === 'default'`, and not-already-subscribed). Not a route; rendered by `AppShell` directly. Full subscribe/unsubscribe flow detailed in §3.3.

### 2.17 Shortcuts & Siri panel (modal, inside Profile)

**Purpose:** Manage Personal Access Tokens that let an iOS Shortcut/Siri automation log an episode watched without opening the app.

**Actions:** list existing tokens (label, created date, last-used date); create a new token (shows the raw secret exactly once, never retrievable again, with a "copy token" button); revoke a token (inline swap-to-confirm, optimistic removal + rollback).

**Data:** `fetchPersonalAccessTokens` / `createPersonalAccessToken` / `revokePersonalAccessToken` (`src/lib/personalAccessTokens.ts`) — table `personal_access_tokens` (`token_hash` SHA-256, never the raw token, `label`, `last_used_at`). Consumed via `Authorization: Bearer <token>` by three Edge Functions: `log-episode-watched`, `log-next-episode-watched`, `whats-next` (shared `resolveUserFromToken()` helper).

**Native translation (high-value, already proven by RN):** the RN app has **already replaced this with real native App Intents** — `mobile/modules/siri-app-intents/` (`LogEpisodeWatchedIntent.swift`, `WhatsNextIntent.swift`, `TVBoxShortcuts.swift`, `AppIntentsAPIClient.swift`, `SiriTokenStoreModule.swift`) still uses a personal-access-token under the hood to call the API, but exposes it to Siri/Shortcuts as first-class App Intents rather than a copy-pasted webhook token. The new SwiftUI app should port this module directly (App Intents + a securely-stored PAT in Keychain), not the webhook-copy-paste web UX.

---

## 3. Cross-Cutting Concerns

### 3.1 Auth & Account Setup

Two materially different systems exist today — **pick one deliberately, don't assume either is "the" spec**:

| | Web | Existing RN app |
|---|---|---|
| Mechanism | WebAuthn/passkeys only, 4 Edge Functions | Supabase Auth, **email OTP** (`signInWithOtp`/`verifyOtp`) |
| Session | `AppUser` JSON in `localStorage`, no expiry, no refresh | Real Supabase Auth session/JWT |
| First-login flow | Username step is baked into the Login screen itself | Separate **Account Setup** screen/state (`accountSetup: 'new' | 'existing'`), reached via `AuthContext.resolveAccount()` matching `auth_user_id`/email against `public.users` |
| Post-login gate | None | **Face ID/Touch ID app-lock** (`BiometricLockScreen`, `useBiometricGate`) before any screen renders |
| Error handling | Generic error card | Dedicated **`AccountErrorScreen`** with Retry, so a transient network failure during account resolution isn't mistaken for "no account" |

RN's `AccountSetupScreen` has two distinct cases worth replicating exactly:
- `'new'` (no `public.users` row matched) → full form: username (with "@" affordance), full name, optional preferred name → `createAccount()`.
- `'existing'` (row matched but `full_name` empty, and setup not previously skipped) → shorter form (name + preferred name only) → `completeProfile()`. Has a "Skip for now" link that persists a per-user flag (`tvbox_profile_setup_skipped:<id>`) so it won't re-prompt, and a "Sign out" escape hatch.

Validation: username regex + Postgres `23505` unique-violation caught and mapped to "username taken" / "email already exists". **There is no "resend verification email" button** — OTP doubles as both sign-in and sign-up, so no separate confirmation-resend flow is needed.

**The "AuthHero" component** (shared header on Login + Account Setup, RN-only today): a circular logo badge (~84pt) with a soft pulsing glow and a title/tagline. The glow must be a **real native shadow cast by the badge's own opaque circular wrapper view** (animated `shadowOpacity` oscillating ~0.35↔0.75 on a ~2.2s sine-ease loop), with image-clipping (`clipShape`) applied to a *separate inner view* — not the shadow-casting outer view, or the clip will also clip the shadow. The RN bug this fixed: an earlier implementation rendered a separate, larger, opaque "glow" disc behind the badge, producing a visible hard ring where two differently-toned opaque circles met. In SwiftUI: apply `.shadow(color:radius:)` to an outer `Circle`/`RoundedRectangle` shape, clip the image via `.clipShape(Circle())` on an inner `Image`, animate opacity with a `.repeatForever(autoreverses: true)` animation.

**Session & route protection:** `ProtectedRoute`-equivalent gating in SwiftUI should be a top-level state machine exactly mirroring RN's `AppGate`: `loading → accountError → (no user) login → accountSetup → (locked) biometricLock → main app`. Each state should be its own full-screen view, not a modal over a half-built main UI.

### 3.2 Theming & "Glass Transparency"

- Web: `light`/`dark` only (no system-follow), toggled explicitly, persisted to `localStorage['tvbox-theme']`; flash-of-wrong-theme avoided by an inline `<html>` boot script read synchronously before React mounts. Plus an independent **3-way "Glass transparency" setting (System/Reduced/Full)** that disables backdrop-blur entirely when set to Reduced — functionally this *is* iOS's "Reduce Transparency" accessibility setting, so on iOS it can likely be dropped as a user-facing toggle and simply respect `UIAccessibility.isReduceTransparencyEnabled` / `.accessibilityReduceTransparency` environment value for free.
- RN: **does** follow the OS color scheme automatically (`useColorScheme()`), which surfaced a real, documented bug: NativeWind v4's own color-scheme listener can lag or get "stuck" so already-mounted components don't restyle when the OS theme flips (tracked upstream as `nativewind/nativewind#1626`). The fix that shipped: key the entire subtree under the theme provider by the current color scheme (`<ThemeProvider key={colorScheme}>`), **force-unmounting and remounting everything below it** (auth, all screens, all providers) on every system theme change, trading "lose any in-flight local state on a theme flip" for "never silently show the wrong theme." A second, related fix moved several screens' root layout from Tailwind/NativeWind utility classes to explicit inline styles reading from a `useThemeColors()` hook, because NativeWind's reactivity bug was suspected to also cause a reported "content pinned to the bottom instead of centered" layout bug on the Login screen.
- **Native translation:** none of this NativeWind-specific fragility applies to SwiftUI — `@Environment(\.colorScheme)` updates views in place correctly and does not need a force-remount workaround. Treat this RN history as a cautionary note about *why* layout-critical structure should prefer native layout primitives (`VStack`/`HStack`/`.frame`) over any CSS-like abstraction, not as a pattern to port.

### 3.3 Push Notifications & App Badge

Two independent delivery channels exist server-side today, fanned out from one `notifications` table:

- **Web Push (VAPID):** browser subscribes via `PushManager`, app upserts `{user_id, endpoint, p256dh, auth}` into `push_subscriptions` (unique on `endpoint`).
- **Expo push tokens:** RN registers via `expo-notifications`, stored in `expo_push_tokens` (`token` unique, `platform`, `user_id`).
- A Postgres trigger `trg_send_push_on_notification` (`AFTER INSERT ON notifications`) calls `send_push_on_notification()`, which does a `pg_net` HTTP POST to the `send-push` Edge Function with the new row. That function builds `{title, body, url}` per notification type (`follow` → "New follower", `show_rated` → "@user rated a show", `show_finished` → "@user finished a show"; deep-link URLs point at the hosted web app's hash routes) and sends in parallel to: (a) all of that user's `push_subscriptions` via the `web-push` npm package, pruning subscriptions that come back 404/410 "gone"; (b) all of that user's `expo_push_tokens` via Expo's push API, pruning tokens Expo reports `DeviceNotRegistered`.
- **Native iOS should add a third delivery path: real APNs device tokens**, stored in a new/parallel table (or reusing `expo_push_tokens`' shape with a `platform='ios-apns'` row), with `send-push` extended to call APNs directly (or keep going through Expo's push service if Expo's APNs relay is retained operationally — a backend decision outside this spec's scope, but the Edge Function's branching structure already supports adding a third parallel send path cheaply).
- **Onboarding:** offered at most once per device ever, only if permission is still `.notDetermined`/default and the user isn't already subscribed — replicate this "ask once, respect the answer forever" policy natively (`UNUserNotificationCenter` permission request gated by a persisted "already asked" flag).
- **App Badge:** driven purely by the **unseen-notifications count** polled every 60s (no other source feeds it) — on iOS this becomes `UNUserNotificationCenter.current().setBadgeCount(_:)`, ideally updated by a silent push rather than a client poll once APNs is wired up.

### 3.4 Supabase Data Layer — Schema & Conventions

**No Supabase Realtime is used anywhere in either app** — confirmed zero `.channel()`/`postgres_changes` usage. All "live" behavior is plain polling (notifications, 60s) or fetch-on-mount. A native rewrite has no Realtime-channel parity requirement; a foreground/background-lifecycle-aware polling timer reproduces today's behavior exactly, though adding Realtime for the Activity feed would be a legitimate *enhancement* beyond parity.

**Every table** (schema source: `supabase/schema.sql`):

| Table | Purpose |
|---|---|
| `users` | Core account: `id`, `email` (unique), `username` (unique), `created_at` |
| `show_ratings` | One 0.5–5★ rating per `(user_id, show_id)`, upsert-keyed, denormalized show name/poster |
| `season_ratings` | One rating per `(user_id, show_id, season_number)` |
| `episode_watched` | Core watch log, one row per episode per user; `watched_at_unknown` flag for "watched a while ago" backfills, `runtime_minutes` for hours-watched stats |
| `episode_watched_show_summary` (view) | Server-aggregated per-`(user_id, show_id)` rollup (watched_count, total_episodes, last_watched_at, runtime sum) — avoids shipping every raw row to the client |
| `episode_watched_undated_summary` (view) | Rollup of just the undated backfill rows |
| `show_streaming_overrides` | Shared (not per-user), manually-curated "where to watch" correction, one row per `show_id`, last-editor-wins |
| `watchlist` | "Want to watch," independent of progress, unique per `(user_id, show_id)` |
| `show_rewatches` | **Append-only** rewatch log — no unique constraint, duplicates intentional |
| `show_lists` / `show_list_items` | User-curated named show lists and their members |
| `show_started` | Explicit "I'm watching this" marker for a show with zero episodes logged (avoids faking episode 1) |
| `show_watching_dismissed` | Soft "hide from Now Watching for now," auto-clears on any new progress |
| `show_dropped` | Explicit "I stopped watching" status, surfaced in a Dropped tab |
| `follows` | `follower_id`/`followed_id` social graph, unique pair, self-follow blocked by a `check` constraint |
| `notifications` | Unified feed (`follow`/`show_rated`/`show_finished`), fanned out by triggers, `seen_at` pruned ~1 day after being seen |
| `push_subscriptions` | Web Push subscriptions (browser) |
| `expo_push_tokens` | Native push tokens (Expo/RN) |
| `webauthn_credentials` / `webauthn_challenges` | Passkey public keys / short-lived WebAuthn challenges — service-role only, no client RLS policies |
| `personal_access_tokens` | Shortcuts/Siri API tokens, `token_hash` only (SHA-256), raw token shown once at creation |
| `episode_ratings`, `rating_reactions` | **Legacy/dropped** — no longer read or written; superseded by `show_ratings` |

**DB-side trigger logic** (all `security definer`, trigger-only — EXECUTE revoked from clients): `notify_on_follow()`, `notify_on_show_rating()` (fires on INSERT only, not UPDATE — editing a rating doesn't re-notify), `notify_on_show_finished()` (fires on `episode_watched` INSERT/UPDATE, checks the watched-count-vs-total-episodes crossing, de-dupes per show), `send_push_on_notification()` (the `pg_net` fan-out described in §3.3).

**Universal write conventions to replicate exactly:**
- Nearly every per-user-per-show table is **upserted** on a natural composite key — `show_ratings`/`watchlist`/`show_started`/`show_dropped`/`show_watching_dismissed` on `(user_id, show_id)`; `season_ratings`/`episode_watched` add `season_number`[`, episode_number`]; `show_streaming_overrides` on `show_id` alone. Only `show_rewatches` is plain-insert (duplicates intended).
- **Denormalization, not joins, for show metadata:** every per-show row snapshots `show_name`/`show_poster_path` (and sometimes `show_total_episodes`) at write time rather than joining a `shows` table — there isn't one. TMDB is fetched live only for *current* detail screens; history/lists render from the snapshot.
- **Pagination:** PostgREST caps responses at 1000 rows/request. `fetchPaginated()` fetches page 1, learns the true count, then fires all remaining `.range()` pages **in parallel**. Any native client hitting the same REST endpoints needs equivalent range-based pagination — the Swift Supabase SDK's `.range(from:to:)` builder maps directly.
- **Optimistic UI + undo is the default mutation pattern app-wide**, not an exception: local state updates immediately, the write follows, failures roll back with an error toast, and most removals (watchlist, dropped, list membership, unfollow, rewatch delete) offer a timed inline "Undo" that re-inserts/re-upserts the exact prior row.

### 3.5 Third-Party Integrations

| Service | Base | Auth | Used for |
|---|---|---|---|
| TMDB | `api.themoviedb.org/3`, images `image.tmdb.org/t/p` | `api_key` query param (`VITE_TMDB_API_KEY`) | Search, trending, genres, show/season detail, episode lists, posters/backdrops/stills, watch-providers (JustWatch-sourced) |
| OMDb | `www.omdbapi.com` | `apikey` query param | IMDb rating + Rotten Tomatoes score, looked up by IMDb id, cached |
| TVmaze | `api.tvmaze.com` | none | "Corrected" episode air dates (more accurate than TMDB's for predicting the next unreleased episode), resolved via IMDb-id lookup |
| Rotten Tomatoes | n/a | n/a | No API — `rottenTomatoesUrl(title)` builds a **guessed** deep-link slug from the show title, not a verified match |

All three real APIs are cached only in **in-memory, session-lifetime `Map`s** on web — no disk persistence, no TTL-based invalidation (the one explicit invalidation is the streaming-platform cache, cleared after a manual override change). **A native rewrite should decide on a real on-disk cache** (e.g. `URLCache` configured for these hosts, or a small SQLite/`SwiftData` cache keyed by TMDB id) since today's behavior ("cache resets every reload") is a web-platform limitation, not a deliberate design choice worth preserving.

Streaming-provider "badge" selection applies a deny-list of regexes to avoid picking a misleading provider: excludes reseller/channel add-ons (e.g. "Amazon Channel," "Apple TV Channel"), live-TV bundles (YouTube TV, Hulu+Live TV, Sling, etc.), and cable-network apps (TBS, FX, AMC, etc.) before falling back to the first subscription (flatrate) provider, then free-with-ads.

### 3.6 Widgets

**NextEpisodeWidget** (`mobile/ios/ExpoWidgetsTarget/`, generated from a JS/TSX source by the `expo-widgets` Expo plugin — not hand-authored Swift):
- iOS Home Screen widget, display name "Continue Watching," supports `.systemSmall`/`.systemMedium`.
- Shows `showName`, `seasonNumber`, `episodeNumber` for the current "now watching" show (or an empty "Nothing in progress" state).
- Data flow: the Home tab calls an `updateSnapshot({...})` bridge function whenever its already-fetched "now watching" + season-progress state changes — **no separate network call from the widget itself**, and no explicit App Group/UserDefaults plumbing visible at the app layer (handled internally by `expo-widgets`).
- **Native rewrite:** build a real `WidgetKit` extension with an `AppIntentTimelineProvider` (or plain `TimelineProvider`) reading from a shared `UserDefaults(suiteName:)` App Group, written by the main app whenever "now watching" changes (mirroring Home's existing `onProgress`-adjacent recompute), and call `WidgetCenter.shared.reloadTimelines(ofKind: "NextEpisodeWidget")` after each write. Widget sizes/content (show name + S/E) should carry over unchanged; consider adding a Lock Screen widget family given iOS 26/27 conventions.

### 3.7 iOS-only native modules already proven in the RN app (worth porting, not re-designing)

- **`mobile/modules/siri-app-intents/`** — `LogEpisodeWatchedIntent.swift`, `WhatsNextIntent.swift`, `TVBoxShortcuts.swift`, `AppIntentsAPIClient.swift`, `SiriTokenStoreModule.swift`. Real App Intents backed by a securely-stored personal access token, surfaced via a `SiriShortcutsSheet` UI. Port directly into the SwiftUI app; this should fully replace the web's copy-paste-a-webhook-token UX described in §2.17.
- **`mobile/modules/spotlight-index/`** — `SpotlightIndexModule.swift`, `SpotlightIndexAppDelegateSubscriber.swift`, driven by `src/lib/spotlightIndex.ts`. Indexes tracked shows into iOS Spotlight search. No web equivalent (not applicable); carry over as-is.
- **`GlassView` (RN, from `expo-glass-effect`) touch-swallowing lesson:** on RN/iOS, nesting a `Pressable` inside a `GlassView` silently eats its touches regardless of an `isInteractive` prop — the shipped workaround renders `GlassView` as an absolutely-positioned, childless background layer with all interactive controls in a sibling view stacked on top. **This is an RN/bridge-specific bug and does not apply to SwiftUI's native `.glassEffect()`/`Material`**, which doesn't intercept gesture responders the way RN's bridge does — call this out explicitly in any native glass-surface component so engineers don't defensively over-engineer around a problem that can't occur in SwiftUI.

---

## 4. Known RN-vs-Web Divergences

These are places where the two existing codebases disagree; each needs an explicit decision for the new SwiftUI app rather than silently inheriting one side.

1. **Auth mechanism — passkeys (web) vs. Supabase email OTP (RN).** Materially different architectures (custom localStorage session with no expiry vs. real Supabase Auth JWTs). Pick one. RN's approach is more "natively idiomatic" for a Swift app using the official Supabase SDK; passkeys offer strictly better UX (no OTP code to type) but require replicating the 4 custom Edge Functions' trust model.
2. **Account setup is a dedicated screen/state in RN, folded into Login on web.** RN's `AccountSetupScreen` (`new` vs `existing` cases, "Skip for now" persisted per-user) is more robust — adopt RN's state machine.
3. **Biometric app-lock (Face ID/Touch ID) exists only in RN**, gating the whole app post-sign-in. No web equivalent. Likely still wanted natively — worth confirming as in-scope.
4. **Theme handling diverges:** web exposes an explicit Dark/Light toggle with no system-follow; RN follows the OS automatically (and had to work around a NativeWind-specific reactivity bug with a full subtree remount-on-change). Neither workaround is relevant to SwiftUI (`@Environment(\.colorScheme)` just works), but the *product* decision — explicit toggle vs. automatic OS-follow — needs to be made; RN's automatic behavior is likely the right call for a native app.
5. **"Glass transparency" user setting (web, 3-way System/Reduced/Full) has no RN/native equivalent** — RN doesn't expose it because `.accessibilityReduceTransparency`-equivalent behavior should be free from the OS. Confirms §3.2's recommendation: don't build a custom setting, respect the system one.
6. **Push notification channel differs by platform:** web uses Web Push/VAPID (`push_subscriptions`); RN uses Expo push tokens (`expo_push_tokens`). A native Swift app needs a *third* channel (real APNs device tokens) — not a straight port of either existing one. See §3.3.
7. **Privacy Policy is a real in-app screen on web (`/privacy`, deliberately ungated for App Store review purposes) but only an external link on RN** (from the Credits sheet, to the hosted web page). Gap to close: App Store review requires it reachable without sign-in; decide whether to embed it natively or keep linking out.
8. **Site passcode gate exists only on web** (pre-login numeric code gating the whole public GitHub Pages URL) and has no RN equivalent — correctly so, since a native app isn't sitting behind a public URL. Do not port this to the native app.
9. **Shortcuts/Siri integration is a raw webhook-token-copy UX on web, but already real App Intents in RN** (`mobile/modules/siri-app-intents/`). Port RN's native module, not web's UI pattern. See §2.17 and §3.7.
10. **NextEpisodeWidget and Spotlight indexing exist only in RN/iOS** (no web equivalent possible) — both should be ported directly into the new SwiftUI app, ideally as true native `WidgetKit`/`CoreSpotlight` implementations rather than through Expo's generated bridge.
11. **All 12 core data routes are otherwise present on both platforms 1:1** (Login, Home, Activity, Search, Show Detail, Profile, Members, Public Profile, Show Diary, Compare, List Detail, Recap) — these are safe to treat as a single unambiguous spec per §2, with no platform-specific product-behavior disagreement beyond what's listed above.

---

## 5. Summary Counts

- **13 primary screens/routes** documented in §2 (Login, Home, Activity, Search, Show Detail, Profile, Members, Public Profile, Show Diary, Compare, List Detail, Recap, Privacy Policy), plus **4 cross-screen modal/panel features** that aren't routes but are first-class flows (Site Passcode Gate, Notifications Bell, Push Notification onboarding, Shortcuts & Siri panel).
- **~35+ distinct Supabase tables/views** and **4+ Edge Functions families** (WebAuthn x4, push, bug-report, episode-logging x3) underpinning them.
- **3 third-party metadata APIs** (TMDB, OMDb, TVmaze) plus a non-API Rotten Tomatoes deep-link guess.
- **2 native-only subsystems already proven in RN** worth porting wholesale: Siri/App Intents + Spotlight indexing, plus the NextEpisodeWidget.
