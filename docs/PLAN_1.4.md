# TV Box 1.4: the first five minutes

Get more new people from opening the app to a Home with their own show on it. Nothing else goes into 1.4. Delete this file when 1.4 ships, after moving its decisions into [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md).

## Why

New sign-ins from December 21 to 26, 2026, on 1.2, counted with [`first_week.sql`](../supabase/queries/first_week.sql):

| Step | People | Share | Goal for 1.4 |
|---|---|---|---|
| Signed in | 157 | | |
| Made an account | 48 | 31% of sign-ins | 60% |
| Added a show | 9 | 19% of accounts | 50% |
| Came back after a day | 1 of 34 | 3% | 15% |

Of the 109 without an account, 48 were refused because Apple sent no email. The server has accepted them since the morning of December 26. The other 61 left at the account page, which 1.3 shortens. The last row can miss someone who opened the app only briefly.

## Decide first

The recommendation is what gets built unless the owner says otherwise.

| Question | Recommendation |
|---|---|
| Does the app open on the welcome page, or straight in? | Straight in, on Home, for anyone who never signed in on this iPhone. Someone who signed out still gets the welcome page |
| When does iOS ask about notifications? | After the first show is added or the first person followed, not as soon as the account is ready. This replaces the rule in `SKILL.md` and a line in `DEVICE_CHECKLIST.md` |
| When is 1.4 submitted? | When it's ready and 1.3 has been out for a week, so its own effect can be counted first |

## Before any code

- [ ] Check what Apple said about 1.3. If it was turned down, fix that first, from the `v1.3` tag
- [ ] Check that the passkey file is still live: the website's last publish must have passed its own check
- [ ] Run `first_week.sql` for the days since 1.3 came out, if it has
- [ ] Set `MARKETING_VERSION` to 1.4 and start its notes in `WhatsNewNotes.swift`

## The work, in order

### 1. Small fixes

- [ ] A passkey that fails says what to do in plain words ("Couldn't use a passkey right now. Continue with Apple or email instead."), never iOS's own text. In `PasskeyAuthorizer` and `AuthModel`
- [ ] Signing out asks the server for nothing more. Nine reads were refused each time the owner signed out on December 26, probably because the old screens redraw while they fade away
- [ ] `RootView` runs the app check before the notification prompt, so an unanswered prompt can't hold it up

**Done when** each has a test that failed before, and signing out on a real iPhone leaves no refused reads in the logs.

### 2. Look around before signing in

- [ ] `AuthPhase` gains `browsing`: no session, and nobody has signed in here before
- [ ] Visitors get the same tab bar. Home shows popular shows, and Search and show pages work as they do for members. Activity and Profile each say what they're for, with one Sign In button
- [ ] Start Watching, the watchlist, ratings, marks, lists, and following open the sign-in sheet, naming the show. After sign-in the app does what was tapped, once. Cancelling returns to the same page
- [ ] The views take a visitor instead of assuming an `AppUser`. One place decides whether something needs an account, so no view checks for itself
- [ ] Links, Handoff, and Spotlight open a show for a visitor too
- [ ] Apple's age check, where the law asks for it, comes before browsing as it does for members
- [ ] Server: signed-out people may read `season_splits`, which holds only season numbers, so numbering doesn't change after sign-in. `streaming-guide` gives them the charts it already has and never spends the monthly allowance. Every other table stays closed, with a database test that tries each one
- [ ] Privacy policy, in the app and on the website: what a visitor's iPhone asks for

**Done when** a new install can search, open a show, tap Start Watching, sign up, and find that show on Home, without tapping it twice.

### 3. Popular shows on an empty Home

- [ ] Replaces "Nothing in Progress": a poster grid of what's popular, from the same charts as Search, with Start Watching on each, then Find a Show and Import History
- [ ] The same section is a visitor's Home, so build it with step 2
- [ ] It leaves as soon as there's a show of their own

**Done when** nobody new sees an empty Home, including offline, where it says so and offers Retry.

### 4. Pick your shows

- [ ] Once, right after a new account: "What are you watching?" over a grid of popular posters with a search field, using `PosterGrid` and `chosenMark`
- [ ] Done starts them all, with one Undo. Skip is always there, and so is Import History
- [ ] A show they came to sign up for is already picked
- [ ] Existing members never see it

**Done when** three taps after making an account, Home has shows on it.

### 5. Where are you?

- [ ] Start Watching stays one tap. The show's card then offers "Already Partway Through?" for a show with more than one episode out
- [ ] It opens a sheet with two system wheels, season and episode, and marks everything before that as watched with no date, in one save with one Undo
- [ ] The same choice is in the long-press menu of a Home tile, for shows picked in step 4
- [ ] Friends get no pushes and no feed full of old episodes from it. `trg_notify_on_show_finished` and `GroupActivity` need a test for this

**Done when** starting a show at season 4 takes under ten seconds and tells nobody.

### 6. Notifications, later

- [ ] The system prompt appears after the first show or the first follow
- [ ] Members who already have shows, or already answered, notice no change
- [ ] Settings still turns it on at any time

**Done when** a new account sees no prompt until it has a show.

## Before it's submitted

- [ ] Every new screen: iOS 18, 26, and 27; light, dark, and Increased Contrast; smallest iPhone to 13-inch iPad; largest text; VoiceOver. Add each to `ScreenTourUITests` and `LongNamesUITests`
- [ ] A new `browsing` UI test scenario, and tests for each thing that asks for an account
- [ ] `lint`, `coverage`, `deadcode`, `build`, `backend`, and the affected UI tests. The full UI suite, if the owner asks
- [ ] 1.2 and 1.3 still sign in, make accounts, and save, tried against the live server and undone
- [ ] As a signed-out person, try to read every table and call every function on the live server
- [ ] On the owner's iPhone, from TestFlight: delete the app, install it, and go from nothing to a show on Home
- [ ] What's New, App Store text, TestFlight notes, and App Review notes that say no account is needed to look around. New screenshots only if a pictured screen changed

## Alongside it

- [ ] Once 1.3 has been out for a week or two and `app_checks` shows other people's iPhones passing: turn on `accounts_need_app_check`, then try the attacks again
- [ ] A week after 1.4 comes out, run `first_week.sql` and compare it with the table above

## Not in 1.4

New features, a paid domain, keeping a visitor's shows on the iPhone before they have an account, and everything else under Open in the plan. If 1.4 meets its goals, those come next.
