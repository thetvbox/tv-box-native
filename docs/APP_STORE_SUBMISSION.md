# App Store submission

Everything to enter on App Store Connect (appstoreconnect.apple.com › Apps › TV Box: Show Tracker › Distribution), in the order the pages appear. Copy each grey box as it is. Anything in **[brackets]** is yours to fill in.

TV Box is iPhone and iPad only. Leave the **macOS App** and **tvOS App** entries in the sidebar alone: you don't need to submit them, and submitting the iOS app alone is fine.

## Before you start

- **Build:** the one uploaded **Dec 6 at 7:46 PM**. In TestFlight, check it shows as ready, not processing. Earlier builds have the old sign-up screens, so don't submit those.
- **Try it once on your iPhone:** install that build from TestFlight, sign out, and create a new account with an email that has never used TV Box. It should show one Create Your Account screen with a username, your name, and your birthday, and no invite code. That's exactly what Apple's reviewer will do.
- **Screenshots:** unzip `TV Box App Store Screenshots v3.zip` (the redesigned app, with a made-up member, Jordan Lee; the older zips show the old design).
- **Your phone number**, for App Review's contact details.

## 1. iOS App › 1.0 Prepare for Submission

### App Previews and Screenshots tab

Click each device tab, then **Upload** and choose all 8 images from its folder (each file is named for its device, so they can't get mixed up). Use the light ones, or the dark ones if you prefer how they look.

| Tab | Folder in the zip | Size |
| --- | --- | --- |
| iPhone with Dynamic Island (medium display) | `iPhone (medium display) - Light` | 1206 × 2622 |
| iPhone Duo | `iPhone Duo - Light` | 1398 × 2034 |
| iPad 13" display | `iPad 13-inch - Light` | 2064 × 2752 |
| Apple Watch | leave empty (TV Box has no Watch app) | |

If a file says **File dimensions are invalid**, it went into the wrong tab. Other iPhone and iPad sizes use these automatically.

### Header and Search Results tab

Optional. Leave it empty.

### The fields below the tabs

**Promotional Text** (up to 170 characters):

```
Up Next, ratings, and what your friends are watching, all in one place.
```

**Description:**

```
Keep track of every show you watch, and see what your friends are watching.

• Up Next: every show you're in the middle of, with the next episode, where it streams, and a tap to play it in the service's app.
• Airing Soon: new episodes the day they drop, with notifications and a Live Activity.
• Rate shows, seasons, and episodes, keep a diary, and build lists.
• Follow friends, see their ratings and lists, and compare tastes.
• Search the Top 10 on Netflix, Prime Video, Disney+, HBO Max, and Apple TV, plus what's new and leaving.
• Year in Review, widgets, Siri, and Face ID lock.

TV Box is free, with no ads and no tracking. For adults 18 and older.

Show data and images from TMDB. TV Box uses the TMDB API but is not endorsed or certified by TMDB.
```

**Keywords** (no other apps' names: Apple rejects them under Guideline 2.3.7):

```
tv,shows,tracker,episodes,watchlist,series,binge,friends,ratings,streaming,diary,up next,seasons
```

**Support URL:**

```
https://thetvbox.github.io/
```

**Marketing URL:** leave empty.

**Version:** leave it as `1.0`.

**Copyright:**

```
2026 Tarun Kumar Ravipati
```

**Routing App Coverage File:** leave empty (it's only for map apps).

### Build

Click **Add Build** (or the + next to Build) and choose the one uploaded **Dec 6 at 7:46 PM**. If it asks about encryption, the build already answers it (standard HTTPS only, so it's exempt).

### App Review Information

- **Sign-In Information:** **uncheck** "Sign-in required" and leave the username and password empty. TV Box has no passwords; the notes explain how the reviewer gets in.
- **Contact Information:**
  - First name: `Tarun Kumar`
  - Last name: `Ravipati`
  - Phone number: **[your phone number, with +1]**
  - Email: `ravipatitarunkumar@gmail.com`
- **Notes:** paste this:

```
TV Box is a show tracker for watching TV with friends. Anyone can create an account; no demo account or code is needed.

To sign in: tap Continue with Apple (or Continue with Email with any address you can read, then enter the code that arrives). A new account is one screen: a username, your name, and a birthday (18 or older), then Create.

Safeguards for user-generated content (Guideline 1.2):
- The Terms of Use (https://thetvbox.github.io/terms) have zero tolerance for objectionable content and abusive members. They're agreed to on the sign-in screen and are always in Settings › Terms of Use.
- To report or block a member: open the Profile tab, tap the Members button at the top left, choose a member, and tap the More (•••) button at the top right. It offers Report @name… and Block @name….
- Blocking hides that member's activity, profile, and lists from you right away. Blocked members are listed in Settings › Blocked Members.
- Usernames and list names with slurs or explicit words are refused.
- Every report alerts the developer's iPhone and is reviewed within 24 hours; content that breaks the Terms is removed and the member is removed from TV Box.

Account deletion: Settings › Delete Account removes the account and everything in it.

Show data and images come from TMDB (non-commercial use; TV Box is free with no ads or purchases), with credits in Settings › About › Credits.

Contact: ravipatitarunkumar@gmail.com
```

- **Attachment:** none needed.

### App Store Version Release

Choose **Manually release this version**, so you pick the launch day after approval. (Choose "Automatically release" if you'd rather it go live as soon as it's approved.)

Click **Save** at the top right.

## 2. General › App Information

| Field | Enter |
| --- | --- |
| Name | `TV Box: Show Tracker` |
| Subtitle | `Track shows with friends` |
| Primary Category | Entertainment |
| Secondary Category | Lifestyle |
| Content Rights | **Yes, it contains, shows, or accesses third-party content**, then tick that you have the rights to use it |
| License Agreement | Leave Apple's standard one |

**Age Rating:** click **Edit** (or Set Up Age Rating) and answer:

| Question | Answer |
| --- | --- |
| Parental Controls | No |
| Age Assurance | Yes (TV Box asks for a birthday and turns away anyone under 18) |
| Unrestricted Web Access | No |
| User-Generated Content | Yes |
| Messaging and Chat | No |
| Social Media | Yes (friends' activity, ratings, and lists show in the Activity feed) |
| Social Media Disabled for Users Under 13 | Yes (no one under 18 gets in: the birthday at sign-up, plus Apple's Declared Age Range check where the law asks for it) |
| Advertising | No |
| Profanity or Crude Humor | None |
| Horror or Fear Themes | None |
| Alcohol, Tobacco, or Drug Use or References | None |
| Mature or Suggestive Themes | None |
| Medical or Treatment Information | None |
| Health or Wellness Topics | No |
| Sexual Content or Nudity (all kinds) | None |
| Violence (all kinds) | None |
| Gambling, Simulated Gambling, Contests | No / None |
| Loot Boxes | No |

At the end, if it offers **Age Rating Override** (or "a higher age rating"), choose **18+**, to match the Terms of Use. Click **Done**, then **Save**.

If Apple shows a question that isn't listed here, the answer is **No** or **None**.

## 3. General › App Compliance

Apple added this page recently; the questions may be any of these:

| Question | Answer |
| --- | --- |
| Export compliance / encryption | Uses only standard encryption (HTTPS), exempt. The build already declares this. |
| Content Rights (if it's here instead of App Information) | Yes, third-party content, and you have the rights to use it |
| EU Digital Services Act: trader status | **I'm not a trader** (a free personal project with no business income). If you'd rather not answer, remove the EU countries in Pricing and Availability instead. |
| Regulated medical device | No |
| Government or legal requirements (any country) | No / not applicable |

If anything else is asked, send Claude a screenshot.

## 4. Trust & Safety › App Privacy

**Privacy Policy URL:**

```
https://thetvbox.github.io/privacy
```

**User Privacy Choices URL:** leave empty.

Click **Get Started** (or Edit) under Data Collection, answer **Yes, we collect data from this app**, and tick exactly these:

| Category | Type |
| --- | --- |
| Contact Info | Name |
| Contact Info | Email Address |
| Identifiers | User ID |
| User Content | Photos or Videos (from 1.3, for profile pictures) |
| User Content | Customer Support |
| User Content | Other User Content |
| Diagnostics | Other Diagnostic Data |
| Other Data | Other Data Types (date of birth) |

For **each** type, answer the same three questions:

- Purpose: **App Functionality** only
- Linked to the user's identity: **Yes**
- Used for tracking: **No**

Leave everything else unchecked, then click **Publish**.

## 5. Trust & Safety › App Accessibility

These are Apple's accessibility labels. Choose **iPhone** and **iPad** and tick only what TV Box supports:

| Feature | Tick? |
| --- | --- |
| VoiceOver | Yes |
| Larger Text | Yes |
| Dark Interface | Yes |
| Sufficient Contrast | Yes |
| Reduced Motion | Yes |
| Voice Control | No (not tested yet) |
| Differentiate Without Color Alone | No (not tested yet) |
| Captions | No (TV Box plays no video) |
| Audio Descriptions | No (TV Box plays no video) |

Then **Publish**. This page is optional; skip it if you'd rather.

## 6. Pricing and Availability

(Lower in the sidebar, under Monetization or App Store.)

- **Price:** `USD 0.00 (Free)`
- **Availability:** all countries and regions (or all but the EU, if you removed them above)
- **iPhone and iPad Apps on Apple Silicon Macs:** **uncheck** (TV Box isn't made for the Mac)
- **Apple Vision Pro:** **uncheck**

Click **Save**.

## 7. Submit

1. Go back to **iOS App › 1.0 Prepare for Submission**.
2. Click **Add for Review** at the top right. If it lists something missing, fix that page and try again.
3. Click **Submit for Review**.

Review usually takes a day or two. You'll get an email when it's approved; with manual release, go to the version and click **Release This Version**.

## Version 1.1 (an update to the live app)

Only what changes from 1.0. Everything not listed here (description, keywords, URLs, App Review notes, age rating, App Privacy, pricing) carries over from 1.0 as it is.

1. **Check the build.** TestFlight: the 1.1 build uploaded **Dec 18 at about 8:15 AM** shows as ready, not processing.
2. **Make the version.** Distribution › click **+** beside **iOS App** in the sidebar › type `1.1` › **Create**.
3. **Screenshots.** The new version starts with 1.0's. In each device tab, click **Delete All** (or the x on each), then **Upload** the 8 images from the matching folder of `TV Box 1.1 App Store Screenshots - Dark.zip`:

| Tab | Folder in the zip | Size |
| --- | --- | --- |
| iPhone with Dynamic Island (medium display) | `iPhone (medium display) - Dark` | 1206 × 2622 |
| iPhone Duo | `iPhone Duo - Dark` | 1398 × 2034 |
| iPad 13" display | `iPad 13-inch - Dark` | 2064 × 2752 |

4. **What's New in This Version:**

```
TV Box now works on iOS 18 and later.

• A new graphite app icon that looks right on light, dark, and tinted Home Screens.
• Search: browse each service's Top 10, what's new, and what's leaving before you type.
• Activity: filter by people or genres, with what's on shown as chips you can tap off.
• Home and profiles show up straight away with what you saw last time.
• Fixed: tapping a notification could close the app.
• Better layouts at the largest text sizes, and many smaller fixes.
```

5. **Build.** Click **Add Build** and choose the Dec 18 build. Encryption is already answered.
6. **Release.** Choose **Manually release this version** or **Automatically release** as you like, then **Save**.
7. **Submit.** **Add for Review**, then **Submit for Review**.

Updates usually clear review in a day. Phones update on their own once it's released; anyone on iOS 18 or 26 can now install it too.

## Version 1.2 (an update to 1.1)

The same steps as 1.1, with these changes:

1. **Make the version** as `1.2`.
2. **Screenshots.** In each device tab, **Delete All**, then upload the 10 images from the matching folder of `TV Box 1.2 App Store Screenshots v4.zip`, in their numbered order. The earlier 1.2 zips show older versions of the pages.

| Tab | Folder in the zip | Size |
| --- | --- | --- |
| iPhone with Dynamic Island (medium display) | `iPhone (medium display) - Dark` | 1206 × 2622 |
| iPhone Duo | `iPhone Duo - Dark` | 1398 × 2034 |
| iPad 13" display | `iPad 13-inch - Dark` | 2064 × 2752 |

3. **Build.** Choose the newest 1.2 build in TestFlight.
4. **App Privacy.** Leave the answers as they are, with Photos or Videos unticked: pictures and files are read on the device and never uploaded. The camera needs no form.

## Version 1.3 (an update to 1.2)

The same steps as 1.2, with these changes:

1. **Make the version** as `1.3`.
2. **Screenshots.** Replace all three sets with the 1.3 zip: the show page, Home, Profile, and Search look different.
3. **Build.** Choose the newest 1.3 build in TestFlight.
4. **Description.** Replace its last paragraph with this one, since Trakt asks for its notice there:

   ```
   Show data and images from TMDB. TV Box uses the TMDB API but is not endorsed or certified by TMDB. TV Box uses Trakt but is not endorsed or certified by Trakt.
   ```

5. **App Privacy.** Members can add a profile picture now, so press Edit under Data Collection, tick **Photos or Videos** under User Content, and answer the same way as the rest: App Functionality only, linked to the user, not used for tracking. The camera in Search still reads what it sees on the device and never uploads it.
6. **Once it's out,** ask Trakt for Production access from the app's page at `trakt.tv/oauth/applications` (read-only, with the App Store link, the privacy policy, and Settings › Credits as where its notice shows). Until then its scores keep working on the Development key; Trakt deletes an app key nobody uses for 30 days.

## If Apple rejects it

Read the message in **App Review** in the sidebar, then send it to Claude. The usual reasons and their fixes:

- **Couldn't sign in:** check Sign in with Apple and email sign-in still work on the Dec 6 build, then reply with the steps from the notes.
- **Guideline 1.2 (user content):** point them to the safeguards paragraph in the notes.
- **Metadata:** a keyword or screenshot they didn't like; change it and resubmit.

## After launch

- **Reports, within 24 hours of the alert on your iPhone:**
  1. Open Supabase › Table Editor › `member_reports` and look at the reported member's name and lists.
  2. Remove anything that breaks the Terms: edit their name or list, or delete the member in `users` to remove them from TV Box.
  3. Fill in `reviewed_at` on the report.
- **Limits of the free plans:**
  - A free Supabase project pauses after a week with no activity.
  - Gmail sends at most about 500 sign-in emails a day.
  - Upgrade either if TV Box grows.
- **Keep TV Box free.** TMDB's free data is for non-commercial apps. Before adding ads, subscriptions, or tips, get TMDB's commercial license, and check with Trakt about the IMDb and Rotten Tomatoes scores.
- **New screenshots for a release:** have Claude retake them (`.verify/only-screens` naming `medium-dark`, `ipad-dark`, and `duo-dark`, `.verify/only-tour` naming `testAppStoreScreenshots`, `testAppStoreImport`, and `testAppStoreProfile`, then `./scripts/verify.sh screens`).
