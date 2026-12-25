# TestFlight

What to enter on App Store Connect (appstoreconnect.apple.com › Apps › TV Box: Show Tracker › TestFlight) for a build and its testers. Copy each grey box as it is. Anything in **[brackets]** is yours to fill in.

## What to Test (version 1.1)

On the build's page, under **Test Details**, paste this into **What to Test**:

```
TV Box 1.1 works on iOS 18 and later, not just iOS 27, with bug fixes and polish throughout.

Please try:
- Home: each show is an artwork tile with its service's logo, the next episode, and a tick per episode of the season. Tap a tile to open the show; long-press it to mark the episode watched.
- Activity: friends' ratings and finishes as cards with the show's poster. Tap the bookmark to save a show for later. Tap Filter beside the bell to see only certain people or genres; what's on shows as chips at the top, each with an x to take it off.
- Profile: your watchlist and lists as rows of posters, your stats, and Year in Review (on the page in December and January, and in Settings all year).
- Search: before typing, browse a service's Top 10, what's coming and leaving, services, and genres.
- The new graphite app icon, in light, dark, and tinted home screens.
- On iOS 18: everything above, with iOS 18's own buttons and bars instead of Liquid Glass.
- The Up Next widget: its check button marks the episode watched on iOS 27; on iOS 18 and 26 it opens the show.

Anything that looks wrong, feels slow, or crashes: take a screenshot and use Send Beta Feedback (it appears when you take a screenshot in a TestFlight app).
```

## Inviting a friend (an external tester)

Friends outside the team are external testers. Their first build goes through Apple's Beta App Review, which usually takes less than a day. Later builds of the same version usually don't need it again.

1. **Fill in Test Information once.** TestFlight › **Test Information** in the sidebar:
   - **Beta App Description:**
     ```
     TV Box tracks the shows you watch with your friends: what's next, your ratings, and what everyone is watching.
     ```
   - **Feedback Email:** `ravipatitarunkumar@gmail.com`
   - **Privacy Policy URL:** `https://thetvbox.github.io/privacy`
   - **Beta App Review Information:** **uncheck** "Sign-in required" and paste the same Notes as App Review Information in `APP_STORE_SUBMISSION.md`. Contact details are the same too.
2. **Make a group.** In the sidebar, next to **External Testing**, click **+** and name it `Friends`.
3. **Add your friend.** Open the group, click **+** next to **Testers**, choose **Add New Testers**, and enter their first name, last name, and the email they use for their Apple Account.
4. **Add the build.** In the group, click **+** next to **Builds** and choose the newest 1.1 build. Use one uploaded after iOS 18 support landed; earlier builds open only on iOS 27. Then click **Submit for Review**.
5. **When Apple approves it**, your friend gets an email. On their iPhone they install the free **TestFlight** app from the App Store, open the email, and tap **View in TestFlight**, then **Install**.

If email is awkward, turn on **Public Link** in the group instead and text them the link. Anyone with the link can join, so turn it off once they're in.

## Every new build

- Internal testers (the team) get it as soon as it finishes processing, usually 10 to 30 minutes after upload.
- For the Friends group, add the new build to the group. Paste a short **What to Test** for what changed.
- A build expires after 90 days, so testers need a newer one by then.
