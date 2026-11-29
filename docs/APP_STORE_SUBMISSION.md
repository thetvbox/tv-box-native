# App Store submission

Everything App Store Connect asks for, and why each legal requirement is already covered in the app. The steps only the owner can take are at the end.

## Listing

| Field | Value |
| --- | --- |
| Name | TV Box: Show Tracker (try plain "TV Box" first; App Store names must be unique) |
| Subtitle | Track shows with friends |
| Category | Entertainment (secondary: Lifestyle) |
| Price | Free, no in-app purchases |
| Bundle ID | `com.thetvbox.ios` |
| Version | 1.0 |
| Copyright | 2026 Tarun Kumar Ravipati |
| Support URL | https://thetvbox.github.io/ |
| Privacy Policy URL | https://thetvbox.github.io/privacy |
| License agreement | Apple's standard EULA (the Terms of Use add to it and say so) |
| Terms of Use (for the description or review notes) | https://thetvbox.github.io/terms |

Description:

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

Keywords (100 characters): `tv,shows,tracker,episodes,watchlist,series,binge,friends,ratings,streaming,netflix,diary,up next`

## App Privacy (the "nutrition label")

Tracking: **No**. Every type below is **linked to the user** and used only for **App Functionality**.

| Category | Type | Why |
| --- | --- | --- |
| Contact Info | Email Address, Name | Sign-in codes and the profile |
| Identifiers | User ID | The account |
| User Content | Other User Content | Watched episodes, ratings, lists, follows, blocks, member reports |
| User Content | Customer Support | Report a Problem |
| Diagnostics | Other Diagnostic Data | iPhone model and iOS version sent with a problem report |
| Other Data | Other Data Types | Date of birth (confirms 18+) |

Not collected: location, contacts, photos, browsing, purchases, advertising data, analytics. Push tokens don't count as a device ID. These match `PrivacyInfo.xcprivacy`.

## Age rating

The 18+ minimum comes from the Terms of Use, and the app checks for it two ways: a birthday at sign-up, and Apple's Declared Age Range where the law requires it (Texas now; Utah, Louisiana, and California in 2027). In the questionnaire:

- User-generated content: **Yes** (names, lists, and ratings other members see). Messaging and chat: **No**
- Everything else (violence, sexual content, gambling, drugs, horror, and so on): **None**
- Web access: **No** (links open Safari or streaming apps; there's no in-app browser)
- Then choose **18+** as the override, so the store rating matches the terms

## Content rights

"Does your app contain, show, or access third-party content?" **Yes, and I have the rights to use it**:

| Source | What it supplies | Terms | Where it's credited |
| --- | --- | --- | --- |
| TMDB | Show details, posters, cast, streaming services (from JustWatch) | Free API for non-commercial apps; TMDB logo and "not endorsed or certified by TMDB" notice | Settings › Credits (logo and notice), Terms, Privacy Policy |
| Streaming Availability API (Movie of the Night) | Top 10 lists, arrivals, departures, app links | Commercial use allowed; must say "provided by Streaming Availability API by Movie of the Night" on a page users can see | Settings › Credits |
| TVmaze | Air dates | CC BY-SA 4.0 with a link | Settings › Credits |
| OMDb | IMDb and Rotten Tomatoes scores | Credit with a link | Settings › Credits |
| JustWatch (via TMDB) | Where shows stream | Credit JustWatch | Settings › Credits |
| Open-source packages (Supabase Swift, Apple's Swift Crypto, ASN.1 and HTTP Types, Point-Free's libraries) | The app's code | MIT and Apache 2.0: include the license and NOTICE texts | Settings › Credits › Acknowledgements |

Streaming service names, logos, IMDb, and Rotten Tomatoes appear only to identify them, as the trademarks note in Credits and the Terms says. If TV Box ever earns money, TMDB needs a commercial license first.

## Guideline checklist

| Guideline | How TV Box meets it |
| --- | --- |
| 1.2 User-generated content | Terms of Use with zero tolerance, agreed to on the sign-in screen; a word filter on names and list names in the database; Report on every member's profile (More menu); Block, which hides each member's activity from the other and ends their follows; reports pushed to the moderators' iPhones for review within 24 hours; developer email in Settings |
| 2.1 App completeness | Review notes below give the invite code a reviewer needs |
| 5.1.1(i) Privacy policy | In the app (sign-in screen and Settings) and at the Privacy Policy URL; names every provider, what each receives, how long data is kept, and how to delete it or withdraw consent |
| 5.1.1(v) Account deletion | Settings › Delete Account deletes everything, on the website too |
| 5.1.2 Data use | No tracking, no ads, nothing sold |
| 4.8 Sign in with Apple | Offered beside passkeys and email codes |
| Age assurance laws | Declared Age Range (`com.apple.developer.declared-age-range`) plus an 18+ birthday at sign-up |
| Export compliance | `ITSAppUsesNonExemptEncryption` is NO (only standard HTTPS) |

## Review notes (paste into App Review Information)

> TV Box is a show tracker shared by a group of friends. New accounts need an invite code: **[invite code]**.
>
> To sign in: tap Sign in with Apple (or Continue with Email with any address you can read), then Create an Account, pick a username, enter your birthday (18 or older), and the invite code above.
>
> User-generated content safeguards (Guideline 1.2): the Terms of Use are agreed to on the sign-in screen and are in Settings › Terms of Use. To report or block someone, open Profile › Members, choose a member, and tap the More (•••) button: Report @name… or Block @name…. Blocked members are listed in Settings › Blocked Members. Names and list names with slurs or explicit words are refused. Each report reaches the developer's iPhone and is reviewed within 24 hours. Contact: ravipati.tarun.kumar@gmail.com.

Leave the demo account fields empty: sign-in uses Sign in with Apple, passkeys, or emailed codes, so there's no password to share.

## Screenshots

App Store Connect needs the 6.9-inch iPhone size (1320 × 2868) and, since the app also runs on iPad, the 13-inch iPad size. The screen tour (`./scripts/verify.sh screens`) takes them in light and dark; good picks are Home, Show Detail, Search's Top 10, Activity, Profile, and Year in Review.

## Owner's steps

1. Publish the website, so the Terms of Use and the new Privacy Policy are live at the URLs above (ask Claude to push `thetvbox.github.io`).
2. Turn on report alerts: apply the `member_report_alerts` migration, deploy `alert-member-report`, store its URL as the Vault secret `member_report_alert_url`, and add your own account to `public.moderators` (ask Claude to do these). The APNs secrets `send-apns` uses must be set.
3. In the Apple Developer site, check that the App ID `com.thetvbox.ios` has **Declared Age Range** turned on. Automatic signing usually adds it when the next build is archived.
4. In App Store Connect, create the 1.0 version and fill in the listing, App Privacy, age rating, content rights, and review notes from this page, then attach a build and submit.
5. Whenever a report alert arrives (within 24 hours): open Supabase › Table Editor › `member_reports`, look at the reported member's name and lists, remove what breaks the Terms (edit the row, or delete the member in `users` to remove them), and fill in `reviewed_at`.
6. Keep in mind: a free Supabase project pauses after a week without activity, and Gmail sends at most about 500 sign-in emails a day; upgrade either if TV Box grows.
