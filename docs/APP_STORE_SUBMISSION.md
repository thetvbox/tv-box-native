# App Store submission

What to enter on App Store Connect (appstoreconnect.apple.com › Apps › TV Box: Show Tracker › Distribution). Copy each grey box as it is. The first part is for each update; the rest is what the listing already says, for when something in it has to change.

## Every update

1. **Check the build.** In TestFlight, the newest build of the version shows as ready, not processing.
2. **Make the version.** Distribution › **+** beside **iOS App** in the sidebar › type the version › **Create**. Everything carries over from the last one.
3. **Screenshots**, when they changed. In each device tab, **Delete All**, then upload the images from the matching folder of the newest zip, in their numbered order:

   | Tab | Folder in the zip | Size |
   | --- | --- | --- |
   | iPhone with Dynamic Island (medium display) | `iPhone (medium display) - Dark` | 1206 × 2622 |
   | iPhone Duo | `iPhone Duo - Dark` | 1398 × 2034 |
   | iPad 13" display | `iPad 13-inch - Dark` | 2064 × 2752 |

   **File dimensions are invalid** means a file went into the wrong tab. Other sizes use these automatically.
4. **What's New in This Version**, from the version's section below.
5. **Build.** **Add Build**, then the newest one. Encryption is already answered.
6. **Release.** **Manually release** to pick the day yourself, or **Automatically release**. Then **Save**.
7. **Submit.** **Add for Review**, then **Submit for Review**. Updates usually clear in a day.

## Version 1.3

**What's New in This Version:**

```
• New show pages: tap Start Watching on a new show, then see your next episode first, with IMDb and Rotten Tomatoes scores.
• Profile pictures: a photo, a Memoji, or an emoji.
• Watch Time by month and year.
• Search by actor, by mood, or by what a show is about, or point your camera at a poster.
• Quicker sign-up, and change your name in Settings.
• Safer and more private: your email stays hidden from everyone, and new accounts are checked with Apple.
• Faster pages and many fixes.
```

**Also change these, once:**

- **Screenshots:** all three sets, from `TV Box 1.3 App Store Screenshots.zip`.
- **Description:** paste the one below. The old one promised alerts for new episodes, a Live Activity, and ratings for single episodes, which TV Box doesn't have, and Trakt asks for its notice.
- **App Privacy:** press **Edit** under Data Collection, tick **Photos or Videos** under User Content, and answer as for the rest: App Functionality only, linked to the user, not used for tracking. What the camera in Search sees stays on the iPhone.

## Version 1.6

**What's New in This Version:**

```
• Activity is now Friends, with one button to add or invite someone.
• Rate finished shows on a page of their own, with no accidental ratings.
• Edit your photo, name, and username in one place.
• See your passkeys and remove the ones you don't need.
• Your shows and friends load faster.
```

**App Review Information:** paste the Notes below again. They name the Friends tab and Add Friends, which were Activity and Find People.

**Asking Apple to feature it** (App Store Connect › Apps › Featuring › Nominations): at least two weeks before the release, and up to three months for the most reach. Type: **App Enhancements**. Name: `TV Box 1.6`. The owner is saving it for 1.6, so it can go in months ahead. This is what was written for 1.5; bring it up to date with what 1.6 adds:

```
TV Box answers "what do I watch next?" It keeps your place in every show, says the day the next episode comes out and what to watch before it, and shows what the friends you approve are watching. Version 1.5 adds a private reminder on the day an episode is out, set on the iPhone itself, and an Airing Soon schedule that looks ahead even when you're a season behind.

It's built only for iPhone and iPad, in SwiftUI: Liquid Glass, widgets, Siri and Shortcuts, a Control Center control, Handoff, passkeys, and Apple Intelligence on the device for a spoiler-free catch-up. It supports VoiceOver, the largest text sizes, Reduce Motion, and Increased Contrast.

It's made by one person. It's free, with no ads and no tracking, and only people you approve see what you watch.
```

## Version 1.5

Submitted December 29, 2026, with the build uploaded that morning, and on the App Store the same day.

**What's New in This Version:**

```
• A notification when your shows have a new episode, at a time you pick.
• Airing Soon is now a schedule: the day, the episode, and what to watch first.
• More accurate air dates, in your own time zone.
• Shows load in more places around the world.
• Invite friends from one place, by link or code.
• Rate TV Box from Settings.
```

**Also change these, in the version's page:**

| Field | New entry | Why |
| --- | --- | --- |
| Subtitle | `Know what to watch next` | The words people search for, and what the app is for. The name already says it tracks shows |
| Promotional Text | `Know what to watch next, the day new episodes come out, and what your friends are watching. Free, with no ads.` | Can change at any time, without a review |
| Keywords | `episode,series,watchlist,friends,season,streaming,binge,calendar,rating,diary,anime,kdrama,log,list` | 99 of 100 characters, with nothing the name or subtitle already says |

**Screenshots:** all three sets, from `TV Box 1.5 App Store Screenshots.zip`, in their numbered order, since search shows only the first three: Home, Airing Soon, and Activity.

## Version 1.4

**What's New in This Version:**

```
• Only people you approve see what you watch.
• Find friends by name, or share your link or code.
• Activity is just your friends: what they're watching, day by day.
• Look around before you sign in.
• Starting a show partway through? Pick the episode you're on.
• Year in Review counts the shows you rated season by season.
• New Watch Time comparisons, different for everyone.
```

**Also change these, once 1.4 is submitted:**

- **App Review Information:** paste the new Notes below, with your own username in the brackets.
- **Screenshots:** all three sets, from `TV Box 1.4 App Store Screenshots.zip`. Activity looks different.

## What the listing says

**Promotional Text:**

```
What to watch next, your ratings, and what your friends are watching, all in one place.
```

**Description:**

```
Keep track of every show you watch, and see what your friends are watching.

• Continue Watching: every show you're in the middle of, with the next episode, where it streams, and a tap to play it in the service's app.
• Airing Soon: see when the next episode is out, and add it to your calendar.
• Rate shows and seasons, keep a diary, and build lists.
• Follow friends, react to what they watch, get a Sunday recap, and compare tastes.
• Search by title, actor, or mood, and browse the Top 10 on Netflix, Prime Video, Disney+, HBO Max, and Apple TV, plus what's new and leaving.
• Bring your history from other apps, a file, or a photo.
• Year in Review, widgets, Siri, and Face ID lock.

TV Box is free, with no ads and no tracking. For adults 18 and older.

Show data and images from TMDB. TV Box uses the TMDB API but is not endorsed or certified by TMDB. TV Box uses Trakt but is not endorsed or certified by Trakt.
```

**Keywords** (no other apps' names, which Apple rejects under Guideline 2.3.7):

```
tv,shows,tracker,episodes,watchlist,series,binge,friends,ratings,streaming,diary,up next,seasons
```

| Field | Entry |
| --- | --- |
| Name | `TV Box: Show Tracker` |
| Subtitle | `Track shows with friends` |
| Categories | Entertainment, then Lifestyle |
| Support URL | `https://thetvbox.github.io/` |
| Privacy Policy URL | `https://thetvbox.github.io/privacy` |
| Copyright | `2026 Tarun Kumar Ravipati` |
| Content Rights | Yes, it shows third-party content, and you have the rights to use it |
| License Agreement | Apple's standard one |
| Price | Free, in every country and region |
| Apple Silicon Macs, Apple Vision Pro | Both unchecked |
| macOS App, tvOS App | Leave alone: TV Box is for iPhone and iPad |

### App Review Information

**Uncheck** "Sign-in required"; TV Box has no passwords. The contact is Tarun Kumar Ravipati, `ravipatitarunkumar@gmail.com`, with your phone number.

```
TV Box is a show tracker for watching TV with friends. You can look around without signing in: Home, Search, and every show's page. Anyone can create an account to keep track of shows; no demo account or code is needed.

To sign in: tap Sign In on Home, or Start on any show, then Continue with Apple (or Continue with Email with any address you can read, then enter the code that arrives). A new account is one screen: a username (filled in when Apple shares a name) and a birthday (18 or older), then Create Account.

Members see each other's shows only after a follow request is accepted, unless a member opens up to everyone in Settings › Who Sees What You Watch.

Safeguards for user-generated content (Guideline 1.2):
- The Terms of Use (https://thetvbox.github.io/terms) have zero tolerance for objectionable content and abusive members. They're agreed to on the sign-in screen and are always in Settings › Terms of Use.
- To report or block a member: open the Friends tab, tap the Add Friends button, search for [your username], open the profile, and tap the More (•••) button at the top right. It offers Report @name… and Block @name….
- Blocking hides that member's activity, profile, and lists from you right away. Blocked members are listed in Settings › Who Sees What You Watch › Blocked Members.
- Usernames and list names with slurs or explicit words are refused.
- Every report alerts the developer's iPhone and is reviewed within 24 hours; content that breaks the Terms is removed and the member is removed from TV Box.

Account deletion: Settings › Delete Account removes the account and everything in it.

Show data and images come from TMDB (non-commercial use; TV Box is free with no ads or purchases), with credits in Settings › About › Credits.

Contact: ravipatitarunkumar@gmail.com
```

### Age rating

General › App Information › Age Rating › **Edit**:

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

### App Compliance

| Question | Answer |
| --- | --- |
| Export compliance / encryption | Uses only standard encryption (HTTPS), exempt. The build already declares this. |
| Content Rights (if it's here instead of App Information) | Yes, third-party content, and you have the rights to use it |
| EU Digital Services Act: trader status | **I'm not a trader** (a free personal project with no business income). If you'd rather not answer, remove the EU countries in Pricing and Availability instead. |
| Regulated medical device | No |
| Government or legal requirements (any country) | No / not applicable |

### App Privacy

Each of these is for **App Functionality** only, **linked** to the user, and **not** used for tracking:

| Category | Type |
| --- | --- |
| Contact Info | Name |
| Contact Info | Email Address |
| Identifiers | User ID |
| User Content | Photos or Videos (profile pictures) |
| User Content | Customer Support |
| User Content | Other User Content |
| Diagnostics | Other Diagnostic Data |
| Other Data | Other Data Types (date of birth) |

### App Accessibility

For both **iPhone** and **iPad**:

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

## If Apple rejects it

Read the message in **App Review** in the sidebar, then send it to Claude. The usual reasons and their fixes:

- **Couldn't sign in:** check Sign in with Apple and email sign-in work in the build you sent, then reply with the steps from the notes.
- **Guideline 1.2 (user content):** point them to the safeguards paragraph in the notes.
- **Metadata:** a keyword or screenshot they didn't like; change it and resubmit.

## While it's live

- **Reports, within 24 hours of the alert on your iPhone:**
  1. Open Supabase › Table Editor › `member_reports` and look at the reported member's name and lists.
  2. Remove anything that breaks the Terms: edit their name or list, or delete the member in `users` to remove them from TV Box. If it's the picture, clear `avatar_path` on the member in `users` and delete their folder in Storage › `avatars`; the picture's address works until the file is gone.
  3. Fill in `reviewed_at` on the report. Once a week, look for reports without one.
- **Limits of the free plans:**
  - A free Supabase project pauses after a week with no activity.
  - Gmail sends at most about 500 sign-in emails a day.
  - Upgrade either if TV Box grows.
- **Keep TV Box free.** TMDB's free data is for non-commercial apps. Before adding ads, subscriptions, or tips, get TMDB's commercial license, and check with Trakt about the IMDb and Rotten Tomatoes scores.
- **New screenshots for a release:** have Claude retake them (`.verify/only-screens` naming `medium-dark`, `ipad-dark`, and `duo-dark`, `.verify/only-tour` naming `testAppStoreScreenshots`, `testAppStoreAiringSoon`, `testAppStoreImport`, and `testAppStoreProfile`, then `./scripts/verify.sh screens`). First put shows with an episode on the way that week in `OfflineAiringNow.csv`, and check their dates.
