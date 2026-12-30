# TV Box Native: plan and decisions

What is true now, what was decided and why, and what is left. The engineering rules are in [`SKILL.md`](../.claude/skills/tv-box-native-development/SKILL.md), and how to work in the code is in the [developer guide](DEVELOPER_GUIDE.md). Record a decision here in one line, and replace the line it overturns; `git log` keeps the history.

## Now

- **Live:** 1.4 on the App Store (December 29, 2026), for iPhone and iPad on iOS 18 and later, built from commit `7a896b1`.
- **Next:** 1.6, faster and steadier ([`PLAN_1.6.md`](PLAN_1.6.md)). 1.5, more people who stay ([`PLAN_1.5.md`](PLAN_1.5.md)), was submitted on December 29, 2026. 1.4, your people and the first five minutes, was released on December 29, 2026.
  For 1.4, [`PLAN_1.4.md`](PLAN_1.4.md) says what's left to turn on, check, and submit.

## Decisions

### Product

| Topic | Decision | Why |
|---|---|---|
| Direction | iOS native first, the web app second (Rule 0) | The web says what the app does, never how |
| iOS versions | iOS 18 and later from one codebase; 26 and 27 get Liquid Glass and the newest touches | Friends on older iPhones; every difference is behind one helper in `Adaptive/` |
| Layouts | Home, Activity, and Profile keep 1.0's layouts; nothing gaudy; colour only for data and what can be tapped | Owner's preference |
| Creating an account | A username filled in from the name Apple shares, and a birthday on wheels. Names are optional and live in Settings › Edit Profile. Create Account is always on and says what's missing | Three in four new Apple sign-ins never finished the older page, which asked for five things behind a small button that stayed grey |
| Who sees what you watch | Only people you approve, for everyone; Settings › Who Sees What You Watch can open it to anyone on TV Box. The server decides, never a screen | Most members are strangers to each other, and any member could read everyone |
| Finding people | By searching, or by a link or code; members are never listed | As Instagram, Apple Music, and Game Center do |
| Follow requests | In `follow_requests`, so a row in `follows` always means approved. Nobody is told they were declined | Everything that read `follows` stays right, on older versions and the website too |
| Popular on TV Box | In Search, over TMDB's trending shows: shows with at least five members in a week, worked out once a day, with a total and no names | Nobody can be picked out |
| What each tab is for | Activity is only the people you follow; everything for finding a show is in Search. Someone who follows nobody is asked to find people, not shown a list of shows | Owner, December 27, 2026: Trending in both was the same list twice |
| What counts as a rated show | One with stars of its own, or with a rated season (`RatedShows`), in Profile, Year in Review, Compare, and Picks for You alike. Most Watched and Busiest Month go by time everywhere | Year in Review counted only whole shows, so it said 5 where Profile said 15 |
| Activity's shape | Watching Now has each friend once; under it a card per friend per day, three things and then Show More. One menu over the feed names the kind it shows. No row of faces and no filter button | A row of faces beside a filter menu was two ways to narrow one page, looked complete with more people off the edge, and wouldn't grow past a dozen friends. Someone's name opens their profile, which already has everything they did |
| The top of each tab | Its name large at the top left, buttons at the right, headings and cards at the page's margin. Home greets you under its name. Add Friends is on Profile | Apple's large titles say where you are; Profile was centred and Home had no name |
| Sideways rows | `PeekingRow` sizes the cards so one is always cut off when there are more | Apple's guidance: part of a card at the edge says there's more |
| Names | Someone you don't follow is shown by first name and @username; a display name is only what Home greets you by | The settings page said so, but searching showed display names |
| Before signing in | A new iPhone opens on Home. Whatever needs an account asks in one sheet and is done afterwards. Someone who signed out gets the welcome page | Most new people never saw a show |
| Sharing the streaming allowance | A country's charts are read at most daily, and less often the more countries are in use, so a month's calls last to its last day. A kept chart drops shows whose last day has passed | December's calls ran out on the 25th with three countries, and Search kept saying "Leaves Dec 26" after it |
| A first show | An empty Home and the picks after signing up both offer Popular on TV Box, then TMDB's trending shows, never a service's chart | Charts name shows by service, and need the monthly allowance |
| Partway through a show | Already Partway Through? on the card of a show just started, or its tile's menu. It marks everything before an episode without a date, and marks without a date tell nobody | Start Watching stays one tap |
| Asking about notifications | After the first show, or the first request sent or received | A new account has nothing to be told about |
| New episodes | Set on the iPhone itself (`EpisodeAlerts`), at most one a day, never naming an episode. Finished shows count when they come back | No server, nothing to store, and no spoilers |
| Airing Soon | Every show in progress with an episode on the way, even one further on than the member's next, which then waits in Continue Watching too. Those only within two weeks, and without their names | Owner, December 28, 2026: watching season 1 of Stick, he wasn't told season 2's finale was two days off |
| Airing Soon's look | A schedule instead of tiles: each day and how far off it is as a heading, then what comes out, where, what's left to watch before it, and a calendar button | Owner, December 28, 2026: the tile was Continue Watching's again, with the day lost in the artwork |
| Airing Soon's shows | A finished show is listed once its new season has a date. Each row says where that season comes out, not where the show is, or where the season before it is until TMDB lists it | Older seasons are sold on: Yellowjackets is on Netflix, but its new season is on Paramount+. Home's cards and a show's Watch button go by the season in progress for the same reason |
| Adding friends | One button, Add Friends, at the top of Profile and nowhere else, over requests, inviting, and following back. An empty Activity leads there too | Owner, December 29, 2026: it was on two tabs. Duolingo, Instagram, and Strava all keep it with your profile, away from the feed |
| What Search is for | Shows and the people in them. Friends are found in Add Friends, never in Search: no @ names, no Friends side, no row pointing to them | Owner, December 29, 2026: friends among shows felt out of place |
| Activity's name | Activity, after a day as Friends | Owner, December 29, 2026. It's a feed of what friends did, which Letterboxd calls the same |
| Rating from Profile | A Rate button on each show opens a page with its poster and large stars. Nothing is saved until Rate is pressed, and then the next show slides in. A show's own page keeps its stars, where there's only one show to rate | Owner, December 29, 2026: stars in a list rated a show at a stray tap |
| Editing your profile | One Edit Profile sheet from the top of Settings: photo, names, and username, shown as they'll look while they change, and one Save. Profile only shows them | Owner, December 29, 2026. Contacts and Instagram do the same |
| Changing a username | Five times a day at most. The old one opens the same profile, and is nobody else's, for 30 days | Links already shared keep working, and nobody can pose as someone who just changed theirs |
| Passkeys | Settings says On or Off and lists each with the app that keeps it, when it was made, and when it was last used. Removing one tells the password app too, from iOS 26. Whoever has none is told what one is for | Owner, December 29, 2026: signed in with a passkey, he was still only told to add one |
| Inviting | One page, Invite Friends, with the code and the link, from Add Friends. My Code and a second share button are gone | Owner, December 28, 2026: the same link was offered twice |
| Shared links | A real path for previews with the page after a # for the app, such as `/u/#/u/name`. Opened in a browser on an iPhone, the page leads with the app | Checked on iOS 18, 26, and 27: iOS opens the app itself. It opens Safari when that was chosen once, or when the link is typed there |
| Joining from a link | The website copies the link and the member pastes it when picking shows. No App Clip yet, and no guessing from a phone's network details | Nothing survives an install on iOS except the clipboard and an App Clip, and Apple forbids fingerprinting. Its own Paste button asks for no permission |
| Someone with no show | One quiet notification two days on, through iOS's provisional permission, which saves no token | They haven't been asked about notifications yet, and one reminder is enough |
| Starting a show | A show nobody started leads with one **Start Watching** button, with its service and the watchlist as small round buttons beside it. Starting it turns the same spot into Watch and Mark Watched. A show that isn't out leads with Add to Watchlist | Starting is the likeliest next step on such a page, and Apple's guidance is one prominent button for it. Hidden in the bar's menu, it was found only by ticking an episode |
| Starting from elsewhere | Long-press any poster, or swipe a watchlist show to the right | The show page isn't the only place people decide |
| Posters | A tap never marks anything watched | Marks come only from words that say so |
| "New" on Home | New Season until the season is started, New Episode for a show airing now, and nothing otherwise | A blanket New meant nothing |
| Scores | Trakt is the only source of IMDb and Rotten Tomatoes scores, through its read-only Production app (granted December 26, 2026) | It knew 146 of 156 test shows, more than OMDb and Wikidata together |
| Credits | Sources are named only in Settings › Credits | Credit lines on every page read as clutter |
| Search | One field for titles, people, moods, and plain words; no Ask button. Rules read it first, and Apple Intelligence only what they can't | Works on every iPhone, at once and offline |
| Air dates | TVmaze's before TMDB's (`EpisodeSchedule`), matched by an episode's name, then its number when the two dates are close. A channel's time is turned into the member's own day; streaming has no time, so it keeps its official date | Checked on December 28, 2026, on 91 shows airing then: about 30 of 415 episodes differed. TMDB has Apple TV's a day early and Paramount+'s on its channel's later day, and TVmaze numbers some shows its own way |
| TMDB's address | `api.themoviedb.org`, and its older `api.tmdb.org` where that can't be reached; whichever answered last is asked first (`AddressPicker`) | Mainland China and some networks block the usual one, and a server of our own would cost money |
| Asking for a rating | Apple's prompt, after three days of use and right after a finished show or the tenth episode marked on Home, once per release and four months apart | People rate what they've just enjoyed, and too many asks annoy |
| Apple Intelligence | On the device only, and everything it says is checked against TMDB | Nothing is taken on trust |
| Watch Time's comparisons | A new order for each member every day; Apple Intelligence picks what suits their shows from a fixed list, and the app does the sums | It matches shows well but makes up how long things take |
| Picks for You | Two facts on each card, never a guess at feelings | Written reasons were long and vague |
| Import | TV only. No share extension: TV Box opens the file types it reads | Apple gives an extension no way to open its app |
| Import from services | Exported files only, never a streaming service's sign-in | Services don't allow it |
| Calendar | Apple's own event sheet | It needs no permission |
| Year in Review | On Profile from December 1 to January 31; in Settings and Watch Time all year | As Apple Music and Strava do |
| Profile pictures | A photo, a Memoji sticker, an emoji, Image Playground, or initials; only the finished 512-point JPEG leaves the iPhone | Apps can't read a member's Memoji, so the emoji keyboard's stickers are the way in |
| Image Playground | Loaded while the picture sheet is open, and shown from there | SwiftUI's own sheet starts it on the tap, which takes seconds |
| App lock | Off by default, with a privacy cover in the app switcher | How Notes and WhatsApp do it |
| Not ported | The site passcode and the glass-transparency switch | No public address, and iOS has Reduce Transparency |

### Engineering

| Topic | Decision | Why |
|---|---|---|
| Modules | `TVBoxCore` ← `TVBoxDesignSystem`, `TVBoxData` ← one module per feature; the app holds wiring and views | Logic is tested in seconds without a simulator |
| Project file | Generated from `project.yml` by XcodeGen, never committed | New targets need no Xcode |
| Sign-in | Apple, passkey, or email code on Supabase Auth | Real sessions, shared with the web |
| Siri and widgets | App Intents run in the app with its session | One sign-in, nothing to copy or revoke |
| New accounts | Made only in the app, which proves itself with Apple's App Attest (`app-attest`); the website only signs in. The switch `accounts_need_app_check` in `private.switches` is off until most people have 1.3, since older versions can't prove themselves | Scripts can't make accounts, and nobody on an older version is locked out |
| Emails | In `private.member_emails`; `public.users` holds a stand-in | Any member could read everyone's |
| Limits | Every table a member writes has a daily limit (`private.attempts`), set far above real use; imports fit | Nothing automated can flood the database or anyone's phone |
| Season numbering | Only a moderator's `record_season_splits` is taken | It rewrites everyone's history and can't be undone |
| Pushes | Straight to APNs from `send-apns`, each claimed once. Reactions and the Sunday recap go direct, not through `notifications` | The web's list and its type check stay as they are |
| A push's words | Written on the server from rows the sender owns | Nobody can send text of their own |
| UI tests | Only on the owner's Mac. `ui` runs each test once, spread over iOS 18, 26, and 27 and moved on a system every day; `uiall` runs everything on all three before a release | GitHub's Macs can't install every simulator, and the same test three times took 40 minutes |

## Traps

- Never nest a lazy grid in a lazy stack: iOS 26 can freeze. Use `TileGrid`.
- A sheet on a `Group` that is a list row never opens, because the list takes the group apart. Use a stack.
- iOS 18 takes no more taps if the page under a sheet is replaced while the sheet is up. `AccountGate.leave()` closes every sheet first.
- A page fading away still takes taps, and what they open is there when its path is used again. Turn off its hit testing first.
- iOS 18 cancels a pull to refresh as soon as the page redraws, so pages use `pullToRefresh`, which runs in a task of its own.
- A list tints the icon of a `Label`, which hides it on a filled button in the same colour; the show card's buttons lay theirs out themselves.
- The app's key isn't a token, so a function that people without a session call needs `verify_jwt = false` and has to check who's asking itself.
- Links in a context menu don't navigate; push through the tab's path.
- Glass buttons near each other share one container, or the contrast audit fails.
- A word with `minimumScaleFactor` makes the audit call its neighbours clipped.
- Change only the layout with the text size (`AnyLayout`), never the view, or the audit loses the text.
- App Intents metadata takes only literal strings.
- No key path to a property whose setter is newer than iOS 18.
- `ui` runs the last build, so run `build` after changing a UI test.
- A new permission also goes in `PERMISSION_KEYS` in `verify.sh`, or `build` can't tell its words are missing.
- `ShowVisualSearch` compiles only for iPhones, so `build` never sees it; run `archive` after touching what it uses. In it, `Result` is App Intents' own type, so Swift's is written `Swift.Result`.
- The Simulator has no camera, no Image Playground, and a blank emoji keyboard; test those on an iPhone.
- New tables and functions start closed to members; grant what the app needs in the same migration.
- An Edge Function's file can't end in `test.ts`, even as `app_attest.ts`, or the coverage report leaves it out.
- Supabase runs Edge Functions on an older Deno (2.1.4) than the tests; its Web Crypto lacks some pairings, such as P-384 with SHA-256, so check new cryptography there (`npm i deno@2.1.4`).
- App Attest works only on a real device from TestFlight or the App Store; a build run from Xcode proves nothing to the server.
- Passkeys in the app need the website's `.well-known/apple-app-site-association`. GitHub's publishing step leaves out hidden folders unless told not to, which broke passkeys from December 11 to 26, 2026; each publish now checks the file. The address `thetvbox.github.io` can't change without everyone making a new passkey.
- `season_splits`, `send-push`, and `report-bug` belong to the website's repository. Compare `notify_on_show_finished` with production before changing it, since both repositories do.

## Production

- **Database:** every migration in `supabase/migrations` is live. Since December 29, 2026, the day 1.4 was approved, older versions can follow only people open to anyone.
- **Edge Functions:** all are deployed.
- **Vault:** `send_push_url`, `send_apns_url`, `member_report_alert_url`, `weekly_digest_url`, `reaction_push_url`.
- **Order for a change:** the migration, then the functions, then the app. Every change is additive, because the website and older versions of the app keep running.

## Open

- [ ] Owner: try what the Simulator can't show, with [`DEVICE_CHECKLIST.md`](DEVICE_CHECKLIST.md): Memoji, the camera, Image Playground, pushes, and a run in Instruments
- [ ] Describing a plot in words TMDB doesn't use still finds little. Private Cloud Compute could answer, and it needs an entitlement from Apple
- [ ] The website doesn't show reactions or a list's own order yet
- [ ] Turn on `accounts_need_app_check` once `app_checks` shows real devices passing and few people are left on 1.2
- [ ] Removing `user_preferences` and `expo_push_tokens`, after checking the website
- [ ] `swift-crypto` 5, once `supabase-swift` allows it
- [ ] Another way to install Periphery before Homebrew turns its formula off on August 12, 2027

## Releases

| Version | What it brought |
|---|---|
| 1.0 | The app: Home, Activity, Search, Profile, show pages, widgets, Siri, pushes, Year in Review |
| 1.1 | iOS 18 and later, the graphite icon, Search's front page, Activity's filters |
| 1.2 | Import from almost any file or photo, plain-words search, Picks for You and Tune, reactions, the Sunday recap |
| 1.3 | A new show page with Start Watching, profile pictures, Watch Time, search by person and by camera, faster pages, accounts checked with Apple, private emails, daily limits |
