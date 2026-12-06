# App Store submission

What to fill in on App Store Connect (appstoreconnect.apple.com › Apps › TV Box), page by page, then how to handle reports once TV Box is live.

## 1. App Information

| Field | Enter |
| --- | --- |
| Name | TV Box: Show Tracker (or plain "TV Box" if it's free; names must be unique) |
| Subtitle | Track shows with friends |
| Primary category | Entertainment |
| Secondary category | Lifestyle |
| Content Rights | Yes, it contains third-party content, and I have the rights to use it |
| License Agreement | Leave Apple's standard one |

**Age Rating** (Edit, then answer the questionnaire):
- User-generated content: **Yes**
- Messaging or chat: **No**
- Web access: **No**
- Everything else (violence, sexual content, gambling, drugs, horror, ads, and so on): **None** or **No**
- If it offers a higher rating than the one it works out, choose **18+**, to match the Terms of Use

## 2. Pricing and Availability

- Price: **Free**
- Availability: all countries and regions

## 3. App Privacy

- Privacy Policy URL: `https://thetvbox.github.io/privacy`
- Do you collect data? **Yes**. For every type below: **linked to the user**, **not used for tracking**, purpose **App Functionality** only.

| Category | Type |
| --- | --- |
| Contact Info | Email Address |
| Contact Info | Name |
| Identifiers | User ID |
| User Content | Other User Content |
| User Content | Customer Support |
| Diagnostics | Other Diagnostic Data |
| Other Data | Other Data Types (date of birth) |

Leave everything else unchecked.

## 4. iOS App › 1.0 › Prepare for Submission

**Screenshots:** upload the 8 in "iPhone 6.9-inch - Light" under the 6.9-inch iPhone size and the 8 in "iPad 13-inch - Light" under the 13-inch iPad size, in their numbered order. They're in `TV Box App Store Screenshots.zip`, with dark versions too if you prefer those, and an iPhone Duo set for a Duo size if App Store Connect lists one. For a new release, have Claude retake them (`.verify/only-screens` naming `large-light`, `ipad-light`, and `duo-light` (and the `-dark` ones), `.verify/only-tour` naming `testAppStoreScreenshots`, then `./scripts/verify.sh screens`).

**Description:**

> Keep track of every show you watch, and see what your friends are watching.
>
> • Up Next: every show you're in the middle of, with the next episode, where it streams, and a tap to play it in the service's app.
> • Airing Soon: new episodes the day they drop, with notifications and a Live Activity.
> • Rate shows, seasons, and episodes, keep a diary, and build lists.
> • Follow friends, see their ratings and lists, and compare tastes.
> • Search the Top 10 on Netflix, Prime Video, Disney+, HBO Max, and Apple TV, plus what's new and leaving.
> • Year in Review, widgets, Siri, and Face ID lock.
>
> TV Box is free, with no ads and no tracking. For adults 18 and older.

| Field | Enter |
| --- | --- |
| Keywords | `tv,shows,tracker,episodes,watchlist,series,binge,friends,ratings,streaming,diary,up next,seasons` (no other apps' names: Guideline 2.3.7) |
| Support URL | `https://thetvbox.github.io/` |
| Copyright | 2026 Tarun Kumar Ravipati |
| Build | The newest build (uploaded 2026-12-05 at 1:37 PM, with the iPad and iPhone Duo layouts) |

**App Review Information:**
- Sign-in required: **uncheck** it and leave the username and password empty (TV Box has no passwords; the notes explain how to get in)
- Contact: your name, phone number, and ravipatitarunkumar@gmail.com
- Notes (put your invite code in):

> TV Box is a show tracker shared by a group of friends. New accounts need an invite code: **[invite code]**.
>
> To sign in: tap Sign in with Apple (or Continue with Email with any address you can read), then Create an Account, pick a username, enter your birthday (18 or older), and the invite code above.
>
> Safeguards for user content (Guideline 1.2): the Terms of Use (https://thetvbox.github.io/terms) are agreed to on the sign-in screen and are in Settings › Terms of Use. To report or block someone, open Profile › Members, choose a member, and tap the More (•••) button: Report @name… or Block @name…. Blocked members are listed in Settings › Blocked Members. Names and list names with slurs or explicit words are refused. Each report reaches the developer's iPhone and is reviewed within 24 hours. Contact: ravipatitarunkumar@gmail.com.

**Version Release:** your choice; "Manually release" lets you pick the day.

Then **Add for Review** › **Submit for Review**. Review usually takes a day or two.

## After launch

- **Reports, within 24 hours of the alert on your iPhone:**
  1. Open Supabase › Table Editor › `member_reports` and look at the reported member's name and lists.
  2. Remove anything that breaks the Terms: edit their name or list, or delete the member in `users` to remove them from TV Box.
  3. Fill in `reviewed_at` on the report.
- **Limits of the free plans:**
  - A free Supabase project pauses after a week with no activity.
  - Gmail sends at most about 500 sign-in emails a day.
  - Upgrade either if TV Box grows.
- **TMDB's free API is for non-commercial apps.** If TV Box ever makes money, get TMDB's commercial license first.
