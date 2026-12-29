# TV Box 1.5: more people, who stay

One aim: more people find TV Box, get to a show of their own, and come back. The order matters, since bringing people to an app they leave after a minute helps nobody.

Delete this file when 1.5 ships, after moving its decisions into [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md).

## What it aims for

The owner keeps the counts behind these.

| | Goal |
|---|---|
| Members who ever saved or rated a show | 50% |
| Members back a day or more after joining | 30% |
| Sign-ins that make an account | 60% |
| Members who follow anyone | 25% |

TMDB's usual address is reported blocked in mainland China and on some networks, where the app would open with no shows in it.

## Decide first

| Question | Recommendation |
|---|---|
| Who is 1.5 for? | Wait for the owner's downloads by territory, from App Store Connect › Analytics. Until then, make it work everywhere and promote it in English |
| A server of our own between the app and TMDB? | No. TMDB's older address, `api.tmdb.org`, gives the same answers for free |
| Movies? | Not in 1.5. Other trackers have them, but they're the biggest change of all and wouldn't fix why people leave |
| Anything in return for a rating or an invite? | Never. Apple's rules forbid it |

## 1. A first show in under a minute

1.4 already asks new members to pick a few shows, offers Import there, and lets anyone look around first. What's left is that shows have to load.

- [x] When TMDB's usual address can't be reached, or stays quiet for three seconds, ask its older one too, take whichever answers, and start with that one from then on
- [x] Give up on a server that goes quiet for 20 seconds, not 60
- [ ] Try it from mainland China, posters too, since those come from an address of their own: a member there, or a paid test phone, whichever the owner prefers
- [ ] Count again a week after 1.4: is picking shows enough, or do people still skip it?

## 2. A reason to come back

- [x] **New episodes.** A notification on the day an episode is out: one a day at most, with every show that has one, at 6 PM unless the member picks another time. The iPhone sets them itself, up to eight weeks ahead, each time the app is opened, so it needs no server and nothing about them leaves the phone
- [x] A new season of a show watched to its end counts too, since Home doesn't show it until an episode is marked
- [x] An episode further on than the member's next one counts too, on Home and in the notifications: someone watching season 1 hears about season 2's finale
- [x] The right day for each: TVmaze's date before TMDB's, never matched to the wrong episode, and in the member's own time zone where a channel's time is known
- [x] New Episodes and its time in Settings › Notifications, on for anyone who allows notifications
- [x] One nudge, two days after someone with no show first sees Home, and never a second. It arrives quietly in Notification Center, with no prompt, because iOS's prompt waits for a first show
- [ ] See a real one arrive on the owner's iPhone, from TestFlight

## 3. More people finding it

- [x] **Links that show something.** The website's pages get a picture, a title, and a description when shared, and Apple's banner that opens or gets the app
- [x] **Invites.** One Invite Friends page, with a code and a link, wherever the app offers it. Someone who joins from a link pastes it, and their friend's profile opens as soon as they're in
- [x] **The app before the website.** A shared link opens the app where it's installed. Where iOS opens the browser instead, the page offers the app first, even to someone signed in there
- [x] **Moving from TV Time.** TV Time closed on July 15, 2026, and TV Box reads its export. A page on the website says so, in words people search for. Never other apps' names in the App Store's keywords, which Apple rejects
- [x] **The App Store page.** The words, around "what do I watch next", are in [`APP_STORE_SUBMISSION.md`](APP_STORE_SUBMISSION.md), and the screenshots are taken. They went in with the submission on December 29, 2026
- **Asking Apple to feature it** moved to 1.6 (owner, 2026-12-29), so it can go in up to three months ahead. The words are in [`APP_STORE_SUBMISSION.md`](APP_STORE_SUBMISSION.md)

## 4. Ratings

- [x] Ask after three days of use, right after a finished show or the tenth episode marked on Home. It was a week and three finished shows, which few members reach
- [x] Rate TV Box in Settings › About, which opens the App Store on writing a review
- [x] Still once per release, at least four months apart, never during setup, and always Apple's own prompt
- [ ] The owner answers every written review in App Store Connect

Sharing the Year in Review isn't one of the moments: the share sheet doesn't say whether anything was shared.

## The owner's part

- [ ] Downloads by territory, as a screenshot
- [ ] Five to ten friends who watch a lot of TV, once 1.4 is out
- [ ] Posts where TV fans talk, such as Reddit, from drafts written with him, following each place's rules about promoting your own app

## Before it's submitted

- [x] The website with pages for shared links is live, before this version's links reach anyone
- [ ] On an iPhone: a shared link opens the app from Messages, and Safari's banner and Open in TV Box do from the website
- [x] Everything in `SKILL.md`'s definition of done, on iOS 18, 26, and 27
- [x] Privacy policy, if what a notification needs changes what's kept: it doesn't, since the iPhone sets them itself
- [ ] The counts behind the goals, taken again
