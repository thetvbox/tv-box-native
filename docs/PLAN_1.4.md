# TV Box 1.4: your people, and the first five minutes

Two things, and nothing else goes into 1.4:

1. **What you watch is yours to share.** Only people you approve see it, and you find people by searching, not by browsing everyone.
2. **More new people reach a Home with their own show on it.**

Delete this file when 1.4 ships, after moving its decisions into [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md).

## Why

**Everyone sees everyone.** On December 27, 2026, TV Box had 65 members, 53 of whom had joined that week, so most are strangers to each other. Members lists all of them, Activity's Everyone names what each one watched, and show pages say who rated what. The screens aren't the whole of it: the server lets any member read every other member's watches, ratings, watchlist, and lists. So the server changes first, and the screens follow.

**Most new people never get to a show.** New sign-ins from December 21 to 26, on 1.2, counted with [`first_week.sql`](../supabase/queries/first_week.sql):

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
| Who sees what I watch, unless I change it? | Only people I approve, for new and existing members. Anyone can switch to Anyone on TV Box |
| What happens to Activity's Everyone? | It went, on December 27, 2026: Activity is only friends, and Popular on TV Box is in Search. It was going to be Trending: what TV Box is watching, as shows and totals, never people. Today no show has the five members it takes to be listed, so it opens with what's trending everywhere, and TV Box's own list takes its place at the top by itself as members join |
| Close the server before 1.4 is out? | Yes, once Apple has approved 1.3: what someone watches becomes readable only by people who follow them. See "The early step" |
| Does the app open on the welcome page, or straight in? | Straight in, on Home, for anyone who never signed in on this iPhone. Someone who signed out still gets the welcome page |
| When does iOS ask about notifications? | After the first show is added, the first person is asked to be followed, or the first request arrives, not as soon as the account is ready. This replaces the rule in `SKILL.md` and a line in `DEVICE_CHECKLIST.md` |
| When is 1.4 submitted? | When it's ready and 1.3 has been out for a week, so its own effect can be counted first |

## What other apps do

| App | Who sees your activity | Asking to follow | Finding people |
|---|---|---|---|
| Instagram | Public or private, private for teens | Requests to approve or ignore on private accounts | Search. Name, username, and picture show even when private |
| Apple Music | People You Approve, or Everyone | Accept or decline | Search, contacts, invitations |
| Game Center | Everyone, Friends Only, or Only You | Requests, by contact or link | Contacts, invitations |
| Strava | Everyone or Followers, for the profile and for activities | Approval when set to Followers | Search, contacts |
| Plex | Set for each kind of activity | Friend requests | Invitations, a link to share |
| TV Time | A Private Account switch | Not checked | Search |
| Serializd | An App Store review tells of someone leaving because there was no private account | Not checked | Not checked |

None of these describes a list of every member. TV Box takes Apple Music's two choices and words, Instagram's request flow, and Plex's link.

## Before any code

- [x] Check what Apple said about 1.3: approved, and on the App Store since December 27, 2026
- [x] Check that the passkey file is still live: the website's last publish must have passed its own check
- [ ] Run `first_week.sql` for the days since 1.3 came out, if it has
- [x] Set `MARKETING_VERSION` to 1.4
- [x] Its notes in `WhatsNewNotes.swift`

## The early step: follow to see

A server change that needs no app update. The owner approves it, and it waits for 1.3 to be approved so nothing changes under Apple's review.

- [x] Watches, ratings, season ratings, watchlist, lists, started, dropped, rewatches, and hidden shows are readable by their owner and the owner's followers only
- [x] In 1.2, 1.3, and on the website, Everyone then shows only people you follow, show pages show only their ratings, and a stranger's profile has no shows on it. Names stay in Members until step 2
- [x] Following is still instant until 1.4, so a stranger can follow someone to see more. The person is told, and can block them
- [x] Database test: as a stranger, a follower, a blocked member, and the owner, against every table and both summary views

## The work, in order

Built and tested by December 27, 2026. On the server, everything but step 4 below is on since that day; the website's change is built and waits to be published with the app.

### 1. Small fixes

- [x] A passkey that fails says what to do in plain words ("Couldn't use a passkey right now. Continue with Apple or email instead."), never iOS's own text. In `PasskeyAuthorizer` and `AuthModel`
- [x] Signing out asks the server for nothing more. Nine reads were refused each time the owner signed out on December 26, probably because the old screens redraw while they fade away
- [x] `RootView` runs the app check before the notification prompt, so an unanswered prompt can't hold it up
- [x] A notification of a kind the app doesn't know is skipped. Today one unknown kind fails the whole list

**Done when** each has a test that failed before, and signing out on a real iPhone leaves no refused reads in the logs.

### 2. Your people

#### What people see

**Privacy, in Settings.** "Who Can See What You Watch": People You Approve (the default) or Anyone on TV Box. "Show Me in Search", on by default. Blocked members, moved here. One line under each says what it does.

**Find People** replaces Members, opened from Activity's bar.
- An empty page with a search field, never a list of members. Results start at two characters, 20 at most, exact usernames first
- A row shows the picture, their first name, and @username. Never a last name, and never what they watch
- Under the field: Invite Friends, My Code, and Follow Back for people who follow you
- `@name` typed in the Search tab finds members too, so there's no wrong place to look

**The Follow button** has four states: Follow, Requested, Following, and Follow Back. Requested takes the request back when tapped. Following someone open to anyone is instant, as now.

**A profile you can't see yet** shows the picture, name, @username, and how many followers and following, with Follow, then a lock and "Only people @name approves can see what they watch." No diary, lists, Compare, or names in follower lists. Report and Block stay in its menu.

**Requests.** Activity gets one row at the top, "Follow Requests" with the faces and a count, only while there are any. The page has Accept and Decline on each row, with a way to the profile. Accepting offers Follow Back on the same row. The push has Accept and Decline buttons that work without opening the app. The person who asked is told when they're accepted, never when they're declined.

**Your followers** each have Remove in their row's menu, with a confirmation. They aren't told.

**Activity** is the people you follow, and nothing else. Before you follow anyone it explains itself and offers Find People and Invite Friends.

**Search** has two lists beside its charts, each with Start Watching and the bookmark in its long-press menu:
- Popular on TV Box: the 20 shows most members watched or started in the last 7 days, ranked, with a total such as "12 members this week". It appears once three shows have five members each, and isn't mentioned before that
- Trending This Week: TMDB's list, as before

**Show pages** name only people you follow: "Friends' Ratings" in place of Group Ratings, and the same for who watched an episode. A TV Box average with no names comes later, for shows at least five members rated.

**Invite Friends** shares `thetvbox.github.io/u/name` through the share sheet. My Code shows the same link as a QR code to point a camera at. With TV Box installed the link opens the profile in the app; without it, the web page leads to the App Store, and the link works once they've joined.

**The first time after updating**, What's New says it plainly: only people you approve see what you watch now, and the people who already follow you still do.

#### How it works

- [x] `users.is_open` (default false) and `users.is_findable` (default true). Members change only their own
- [x] `follow_requests` (asker, asked, created, answered), its own table, so `follows` keeps meaning approved. Everything that reads `follows` today, such as pushes, the Sunday recap, and the feed, stays right without a change
- [x] Functions: `ask_to_follow`, `answer_follow_request`, `take_back_follow_request`, `remove_follower`, `find_members`, `member_card`. Each checks blocks both ways
- [x] Inserting into `follows` directly works only for people open to anyone. 1.2, 1.3, and the website get a plain "didn't save" when they follow someone else
- [x] `private.members_i_can_see()`: you, people you follow, and people open to anyone, without anyone blocked. Every table of what someone watched, and `activity_reactions`, reads through it, as `blocked_member_ids()` does today
- [x] `users` rows are readable for the people you can see, your followers, and either side of a request. Everyone else comes only through `find_members` and `member_card`, which never return a last name, a birthday, or an email
- [x] `follows` rows are readable when you're in them or can see the person they're about. `member_card` gives the two counts
- [x] Limits per member per day: 30 requests, 200 searches, and one notice per person per week however often someone asks again
- [x] Requests and acceptances never go into `notifications`, whose older readers fail on a kind they don't know. 1.4 reads them from `follow_requests` and shows them in the same list
- [x] `popular_shows()` gives a show, its rank, and how many members, never who. Five members is the least it lists, and it's worked out once a day, so nobody can watch a number move and tell who moved it
- [x] Everyone counts towards Trending, private or not, since no one can be picked out. Accounts less than a day old don't count, so new accounts can't push a show up. Imported history and undated marks don't count either
- [x] Members only, and database tests: four members never show, five do, and nothing in the answer identifies anyone
- [x] The feed asks for the rows of the people you follow, instead of every member's. That's also faster, and goes on working as TV Box grows
- [x] The app: `FindPeopleModel` and `FollowRequestsModel` in `TVBoxSocial`; `FollowStore` learns the four states; `MembersModel` keeps only people you know; `ActivityScope` goes, and `TrendingModel` in `TVBoxSearch` holds Popular on TV Box
- [x] Links: `applinks` for `/u/*` in the app's entitlements and in the website's `.well-known` file, and `AppRoutes.openLink` opens a profile

#### The website

- [x] The same server rules apply to it on the same day, so it changes in the same week
- [x] Members becomes a search. Follow asks, and shows Requested. Requests can be answered. A closed profile says so, and offers the app to someone without an account
- [x] Activity's Everyone becomes the same Trending

#### Going wrong

| When | Then |
|---|---|
| Two people ask each other at once | Both requests stand, and each is answered on its own |
| Someone open to anyone switches to People You Approve | Their followers stay, and can be removed |
| Someone switches to Anyone with requests waiting | The requests stay until they're answered, so nobody is let in by surprise |
| Someone who was declined | They still see Requested. After taking it back they can ask again, without another push that week |
| A block | Ends follows and requests both ways, and each is gone from the other's search |
| You unfollow someone | What you kept of them on the iPhone goes too |
| You're offline | Search says so. Follow, Accept, and Decline go back to how they were, with why |
| Someone opens a link to a blocked or deleted member | "No One Found", the same words for both |

**Done when** a stranger, on the app, the website, or the server itself, learns nothing about a member but their picture, name, username, and two counts, and two friends can find each other and see each other's shows within a minute.

### 3. Look around before signing in

**What people see.** The app opens on Home with popular shows. Search and show pages work as they do for members. Activity and Profile each say what they're for, with one Sign In button. Tapping Start Watching, the bookmark, a rating, or a mark opens the sign-in sheet, which names the show: "Sign in to keep track of Severance."

- [x] `AuthPhase` gains `browsing`: no session, and nobody has signed in here before
- [x] After sign-in the app does what was tapped, once, and lands on that show. Cancelling returns to the same page. What was tapped is forgotten when the app quits
- [x] The views take a visitor instead of assuming an `AppUser`. One place decides whether something needs an account, so no view checks for itself
- [x] Links, Handoff, and Spotlight open a show for a visitor too. A link to a person asks for an account
- [x] Apple's age check, where the law asks for it, comes before browsing as it does for members
- [x] Server: signed-out people may read `season_splits`, which holds only season numbers, so numbering doesn't change after sign-in. `streaming-guide` gives them the charts it already has and never spends the monthly allowance. Every other table and function stays closed, with a database test that tries each one
- [x] Privacy policy, in the app and on the website: what a visitor's iPhone asks for

**Going wrong.** Offline, Home says so and offers Retry. If the show already belongs to the account they sign in to, nothing is added twice. If sign-in fails, the page behind it is as they left it.

**Done when** a new install can search, open a show, tap Start Watching, sign up, and find that show on Home, without tapping it twice.

### 4. Popular shows on an empty Home

**What people see.** In place of "Nothing in Progress", a grid of what's popular now with Start Watching on each poster, then Find a Show and Import History. It leaves as soon as there's a show of their own.

- [x] The same charts as Search, TMDB's trending shows where there are none, and Popular on TV Box first once it has shows. Step 5 uses the same list
- [x] The same section is a visitor's Home, so build it with step 3
- [x] Starting one moves its poster into Continue Watching, with a haptic and Undo

**Done when** nobody new sees an empty Home, including offline, where it says so and offers Retry.

### 5. Pick your shows

**What people see.** Once, right after a new account: "What are you watching?" over a grid of popular posters, with a search field above and a Done button that counts what's picked. Skip is always there, and so is Import History.

- [x] Uses `PosterGrid` and `chosenMark`. Search results join the grid, and picks stay picked while the search changes
- [x] Done starts them all, with one Undo. If some don't save, it says which and keeps them picked
- [x] A show they came to sign up for is already picked
- [x] Existing members never see it, and neither does someone who quits halfway and comes back with a show

**Done when** three taps after making an account, Home has shows on it.

### 6. Where are you?

**What people see.** Start Watching stays one tap. The show's card then offers "Already Partway Through?" for a show with more than one episode out. It opens a sheet with two system wheels, season and episode, and one line saying what will be marked: "Marks 42 episodes as watched."

- [x] Everything before the chosen episode is marked watched with no date, in one save with one Undo
- [x] The same choice is in the long-press menu of a Home tile, for shows picked in step 5
- [x] It offers only episodes that are out, leaves specials alone, and follows `season_splits`
- [x] Friends get no pushes and no feed full of old episodes from it. `trg_notify_on_show_finished` and `GroupActivity` need a test for this

**Done when** starting a show at season 4 takes under ten seconds and tells nobody.

### 7. Notifications, later

- [x] The system prompt appears after the first show, the first request sent, or the first request received
- [x] Members who already have shows, or already answered, notice no change
- [x] Settings still turns it on at any time

**Done when** a new account sees no prompt until it has something to be told about.

## Order on the server

1. The early step, once 1.3 is approved.
2. The new columns, table, and functions, which older versions don't notice.
3. The website, using them.
4. Closing `users`, `follows`, and direct follows, on the day 1.4 comes out. From then on 1.2 and 1.3 show only people you know, and can follow only people open to anyone.
5. Everyone's setting starts at People You Approve. Follows that exist stay.

Steps 1, 2, and 5 are on since December 27, 2026, each tried on the live server first. Step 4, `20261227000400_only_people_you_know.sql`, is on since December 29, 2026, just after the website, and passed the same checks.

## Before it's submitted

- [x] Every new screen: iOS 18, 26, and 27; light, dark, and Increased Contrast; smallest iPhone to 13-inch iPad; largest text. VoiceOver by its labels only, so try it once on an iPhone. Add each to `ScreenTourUITests` and `LongNamesUITests`
- [x] New UI test scenarios: `browsing`, and `strangers`, with an open member, a closed one, one who asked, and one who was asked. A test for each thing that asks for an account
- [x] `lint`, `coverage`, `deadcode`, `build`, `backend`, and every UI test on iOS 18, 26, and 27: 290 tests each, all passing on December 27, 2026
- [x] 1.2 and 1.3 still sign in, make accounts, and save, tried against the live server and undone. Once more after step 4
- [x] As a signed-out person, and as a stranger, try to read every table and call every function on the live server. Once more after step 4
- [ ] With two real accounts: ask, accept, decline, remove, block, and open each other's link and code
- [ ] On the owner's iPhone, from TestFlight: delete the app, install it, and go from nothing to a show on Home
- [x] Privacy policy and terms, in the app and on the website: who sees what, what search shows, and that Trending counts everyone without naming anyone
- [x] What's New, App Store text, TestFlight notes, and App Review notes that say no account is needed to look around. New screenshots where a pictured screen changed, Activity among them

## Alongside it

- [ ] Once 1.3 has been out for a week or two and `app_checks` shows other people's iPhones passing: turn on `accounts_need_app_check`, then try the attacks again
- [ ] A week after 1.4 comes out, run `first_week.sql` and compare it with the table above. Count requests sent, and how many were accepted

## Not in 1.4

- **Finding friends from Contacts.** It needs people's address books, and could only match by email, which 26 of 65 members hide
- **Suggested people.** Only six members follow anyone, so there's nothing to suggest from yet
- **Choosing who sees a single show or list, and close friends.** Two clear choices first
- **A TV Box average rating on show pages,** until enough members rate the same shows
- A paid domain, keeping a visitor's shows on the iPhone before they have an account, and everything else under Open in the plan
