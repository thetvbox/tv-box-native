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

- [ ] **New episodes.** A notification when an episode of a show in progress is out: one a day at most, at a time the member picks, with every show that has one. Scheduled on the iPhone from the dates it already has, so it needs no server and works for private accounts
- [ ] A choice in Settings › Notifications, on for anyone who allows notifications
- [ ] One nudge, two days after joining, for someone with no show yet, and never a second

## 3. More people finding it

- [ ] **Links that show something.** The website's pages get a picture, a title, and a description when shared, and Apple's banner that opens or gets the app
- [ ] **Invites.** Someone who joins from a member's link is offered to follow them as soon as they have an account
- [ ] **Moving from TV Time.** TV Time closed on July 15, 2026, and TV Box reads its export. A page on the website says so, in words people search for. Never other apps' names in the App Store's keywords, which Apple rejects
- [ ] **The App Store page.** Keywords and the first three screenshots reworked for "what do I watch next"
- [ ] **Asking Apple to feature it.** Apple wants at least two weeks' notice, and up to three months for the most reach, so it goes in as soon as 1.5 has a date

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

- [ ] Everything in `SKILL.md`'s definition of done, on iOS 18, 26, and 27
- [ ] Privacy policy, if what a notification needs changes what's kept
- [ ] The counts behind the goals, taken again
