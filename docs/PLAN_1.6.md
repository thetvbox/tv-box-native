# TV Box 1.6: faster, steadier, and clearer

The same app, quicker, with fewer loose ends, and with friends, ratings, passkeys, and your own profile each in the one place you'd look.

Delete this file when 1.6 ships, after moving its decisions into [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md). The exact code of 1.5 is the commit `0eb1b85`, for a 1.5.1 if one is needed.

## Done

- [x] **The rules on whose shows you see** work out who's asking once, not for every row: 2.6 ms instead of 112 for the member it was timed with, and nearly every read waits for them
- [x] Home, Profile, Activity, and Find People share one read of a member's shows, which finishes even when Home is left early
- [x] A member's streaming choices are read once, not with every group of shows
- [x] The phone's push token is saved once an hour, not every time the app comes forward
- [x] Nothing more is read once someone signs out
- [x] A country the streaming guide doesn't cover is asked about once a month, not at every visit
- [x] The email sign-in sheet keeps its height as the code page slides in
- [x] Rating a finished show from Profile takes a page of its own and a Rate button
- [x] Activity is Friends, Find People is Add Friends, and Search says what it searches
- [x] Settings lists passkeys, and has one Edit Profile, with a username that can change

## Turned on, December 29, 2026

- [x] The database rules (`20261230000100_know_the_caller_once.sql`), for every version already out: the same answers for every account before and after
- [x] The `streaming-guide` function
- [x] `20261231000100_passkeys_you_can_see.sql` and the `passkey-register-verify` function: every passkey's owner sees their own, and each has another way to sign in
- [x] `20261231000200_change_your_username.sql`

## Next

- [ ] Count a launch's requests again from TestFlight, beside the ones before
- [ ] Time a cold launch and scrolling on the owner's iPhone, with [`DEVICE_CHECKLIST.md`](DEVICE_CHECKLIST.md)
- [ ] Crashes and hangs from App Store Connect, once 1.4 and 1.5 have been out a few days
- [ ] Ask Apple to feature it, as early as there's a date: the words are in [`APP_STORE_SUBMISSION.md`](APP_STORE_SUBMISSION.md)
