# TV Box 1.6: faster and steadier

One aim for now: the same app, quicker and with fewer loose ends. What else goes in waits for the counts a week after 1.5 is out.

Delete this file when 1.6 ships, after moving its decisions into [`IMPLEMENTATION_PLAN.md`](IMPLEMENTATION_PLAN.md). The exact code of 1.5 is the commit `0eb1b85`, for a 1.5.1 if one is needed.

## Done

- [x] **The rules on whose shows you see** work out who's asking once, not for every row: 2.6 ms instead of 112 for the member it was timed with, and nearly every read waits for them
- [x] Home, Profile, Activity, and Find People share one read of a member's shows, which finishes even when Home is left early
- [x] A member's streaming choices are read once, not with every group of shows
- [x] The phone's push token is saved once an hour, not every time the app comes forward
- [x] Nothing more is read once someone signs out
- [x] A country the streaming guide doesn't cover is asked about once a month, not at every visit
- [x] The email sign-in sheet keeps its height as the code page slides in

## Turned on, December 29, 2026

- [x] The database rules (`20261230000100_know_the_caller_once.sql`), for every version already out: the same answers for every account before and after
- [x] The `streaming-guide` function

## Next

- [ ] Count a launch's requests again from TestFlight, beside the ones before
- [ ] Time a cold launch and scrolling on the owner's iPhone, with [`DEVICE_CHECKLIST.md`](DEVICE_CHECKLIST.md)
- [ ] Crashes and hangs from App Store Connect, once 1.4 and 1.5 have been out a few days
- [ ] Ask Apple to feature it, as early as there's a date: the words are in [`APP_STORE_SUBMISSION.md`](APP_STORE_SUBMISSION.md)
