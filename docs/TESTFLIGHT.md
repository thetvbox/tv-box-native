# TestFlight

What to enter on App Store Connect (appstoreconnect.apple.com › Apps › TV Box: Show Tracker › TestFlight) for a build and its testers. Copy each grey box as it is. Anything in **[brackets]** is yours to fill in.

## What to Test (version 1.3)

On the build's page, under **Test Details**, paste this into **What to Test**:

```
TV Box 1.3 has new show pages, profile pictures, and a smarter Search.

Please try:
- A show you haven't started: tap Start Watching, and it joins Continue Watching on Home. The bookmark saves it for later, and the service's logo opens its app.
- A show you're watching: the next episode is at the top, with Watch and Mark Watched.
- Your picture: tap your initials on Profile, then pick a photo, a Memoji, an emoji, or make an image.
- Search: type an actor, a mood, or what a show is about, or tap the camera and point it at a poster.
- Watch Time on Profile: tap a month.
- Your name: change it in Settings › Name.
- Signing out and back in, and if you're new, making an account.
- Import: share a photo or a file from another app to TV Box.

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
4. **Add the build.** In the group, click **+** next to **Builds** and choose the newest build. Then click **Submit for Review**.
5. **When Apple approves it**, your friend gets an email. On their iPhone they install the free **TestFlight** app from the App Store, open the email, and tap **View in TestFlight**, then **Install**.

If email is awkward, turn on **Public Link** in the group instead and text them the link. Anyone with the link can join, so turn it off once they're in.

## Every new build

- Internal testers (the team) get it as soon as it finishes processing, usually 10 to 30 minutes after upload.
- For the Friends group, add the new build to the group. Paste a short **What to Test** for what changed.
- A build expires after 90 days, so testers need a newer one by then.
