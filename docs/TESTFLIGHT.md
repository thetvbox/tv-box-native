# TestFlight

What to enter on App Store Connect (appstoreconnect.apple.com › Apps › TV Box: Show Tracker › TestFlight) for a build and its testers. Copy each grey box as it is. Anything in **[brackets]** is yours to fill in.

## What to Test (version 1.4)

On the build's page, under **Test Details**, paste this into **What to Test**:

```
TV Box 1.4 keeps what you watch between you and people you approve, and makes starting easier.

Please try:
- Find People, from Activity or Profile: search for a friend and ask to follow them, or share your link or code.
- Answering a request, from the notification or from Activity.
- Activity: tap a face to see one friend, or pick a kind of activity from the menu.
- Settings › Who Sees What You Watch.
- A new show you're already partway through: tap Start Watching, then Already Partway Through?
- If you can, delete the app and install it again: look around before signing in, then start a show.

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
