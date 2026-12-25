# On-device checklist

The proof pass in `docs/IMPLEMENTATION_PLAN.md` covers what the simulator can't prove. Run it on a real iPhone with a debug build signed to your team. Tick each line, and write down anything that looks or feels off. A screenshot or screen recording helps.

## The first TestFlight build
`./scripts/verify.sh archive` makes a Release archive numbered by the time it was made, and `./scripts/verify.sh upload` sends it to App Store Connect, both signed by the Apple account in Xcode's settings. Before the first one:
- [ ] In Xcode › Settings › Accounts, sign in with the Apple Developer account for team YN93575Y2Z
- [ ] In App Store Connect, create the app with the bundle ID `com.thetvbox.ios` (name TV Box, primary language English)
- [ ] On the developer website, make sure these App IDs exist with the App Group `group.com.thetvbox.ios`: `com.thetvbox.ios` (also Push Notifications, Sign in with Apple, Associated Domains), `com.thetvbox.ios.widgets`, and `com.thetvbox.ios.notification-service`. `archive` creates any that are missing, since it may change provisioning
- [ ] After installing from TestFlight, check a push arrives: TestFlight builds register for production pushes, which `send-apns` sends to production with the same APNs key
- [ ] In TestFlight, add yourself as an internal tester; the build appears there a few minutes after `upload` finishes processing
- [ ] The app declares no non-exempt encryption, so App Store Connect won't ask about export compliance for each build
- [ ] `https://thetvbox.github.io/.well-known/apple-app-site-association` is live, served without redirects, and lists `YN93575Y2Z.com.thetvbox.ios` under `webcredentials`; without it, passkeys fail on every device

## Before you start
- [ ] Install a fresh debug build: delete the app first, so iOS asks every permission question again
- [ ] Have a second Apple device or iCloud Keychain with a saved TV Box passkey
- [ ] Turn on Settings > Accessibility > Touch > Vibration and System Haptics, so you feel every haptic

## Sign-in
- [ ] On first launch with a passkey saved, the system passkey sheet offers it on its own; one Face ID glance signs you in
- [ ] Cancelling that sheet leaves the welcome screen calm, with no error
- [ ] Sign in with Apple works, both first time and returning
- [ ] Continue with Email: the code from Mail or Messages fills itself above the keyboard and signs in on the sixth digit
- [ ] A wrong code clears the field with an error haptic
- [ ] The welcome glow drifts slowly; with Reduce Motion on, it holds still

## Notifications
- [ ] iOS's own notification popup appears right after the account is ready, and never as an in-app button first
- [ ] Allow it, then from the web app do something that notifies you (a follow, say): the push arrives with the app closed, the app icon badge counts it, and tapping it opens the notifications list
- [ ] Opening the list clears the badge
- [ ] Settings > Notifications shows the status and links to iOS Settings; iOS Settings > TV Box > Notifications links back into the app

## App lock
- [ ] Turn on Require Face ID in Settings; leave the app, come back: Face ID unlocks it with a success haptic
- [ ] In the app switcher, the app shows the privacy cover, not your shows
- [ ] Fail Face ID: the device passcode works as a fallback

## Home
- [ ] Now Watching cards snap one at a time, the next card peeks in, and the artwork drifts as you swipe
- [ ] Tapping a card's checkmark: the symbol fills, a success haptic plays, Undo appears, and the card moves on to the next episode
- [ ] Undo puts the episode back
- [ ] Finishing a season moves the card on to the next season
- [ ] An episode out this week shows the New Episode badge; one not out yet says when it airs
- [ ] Long-press a card: the preview shows the episode's synopsis; Watched On… opens the calendar; Remove from Now Watching works with Undo
- [ ] The Up Next bar sits above the tab bar on every tab, marks the episode, opens the show on Home, and shrinks to the show's name when the tab bar minimizes
- [ ] Pull to refresh works; leave the app for 10 minutes and come back: Home refreshes quietly
- [ ] Marking an episode in Show Detail changes Home's card by the time you go back

## Search
- [ ] Tapping the search field shows recent searches, popular services, and genres
- [ ] Picking a service or genre turns it into a token in the field and shows that service's popular shows
- [ ] While typing, the Filter menu narrows the results, and its counts follow your picks
- [ ] Results come in about a third of a second after you stop typing, and never flash an older query's results
- [ ] A poster zooms into Show Detail, and swiping back zooms out to it

## Show Detail
- [ ] Pulling down stretches the backdrop; the title appears in the bar once the hero scrolls away
- [ ] Swipe actions and the long-press menu on episodes work; the rating control rates by half a star with a haptic
- [ ] Share opens the system share sheet with the show's link

## Profile
- [ ] The header shows your name, @username, and follower counts; tapping Followers or Following opens the list in a sheet
- [ ] Share opens the system share sheet with your profile's link
- [ ] Drag across the Ratings chart: each bar reads its count with a tap of feedback, and the shows at that rating appear below; tapping one opens it
- [ ] Finished opens History ordered by finish date; Episodes opens the Diary
- [ ] The Diary groups by day (Today, Yesterday, then the date), and each row opens its show
- [ ] History: every order works, Service groups the shows by where they stream, and the Filter sheet narrows them; filters with no matches offer Clear Filters
- [ ] Swipe a watchlist show to Remove and a dropped show to Pick Back Up; Undo puts each back
- [ ] New List asks for a name in a system alert, and the list appears with its count

## Members
- [ ] Members lists everyone A to Z; the letter index on the right jumps between sections, and search narrows by name or username
- [ ] Follow turns into Following with a symbol change and a haptic; a swipe or long-press follows or unfollows too, and Unfollow offers Undo
- [ ] A follow made here shows up on the web, and the other person gets the follow notification

## What's New and Credits
- [ ] After updating from a build with older notes, What's New appears once and Continue closes it; a fresh install doesn't show it
- [ ] Settings › About opens What's New and Credits, and each credit opens its website

## Phases 6 to 10
- [ ] Widgets: Home Screen small, medium, and large, and the Lock Screen widgets show Up Next with posters; the check on a widget marks the episode without opening the app; nothing overflows at the largest text size
- [ ] Control Center and the Action button: the TV Box control opens Up Next, and updates after you mark an episode in the app
- [ ] Siri: "What's next in TV Box" and "Log the next episode in TV Box" answer in full words ("season 2, episode 5") and show the short code
- [ ] Spotlight finds your shows; signing out removes them
- [ ] Pushes: a rating push shows the poster; Follow Back and Add to Watchlist work from the notification without opening the app
- [ ] Catch Me Up writes a recap with Apple Intelligence on a supported iPhone, and says why when it can't
- [ ] Handoff: a show open on the iPhone appears on the Mac or iPad, and opening it there lands on the same show
- [ ] Activity updates live when a friend marks an episode on the web
- [ ] Year in Review plays through, and its share card shows your year; its card is on Profile only in December and January, and Settings and Watch Time open it any day
- [ ] Search: the camera in the search field asks once, sees upright in portrait and landscape, finds a poster by itself, the light works, a picked photo is read, and turning the camera off in Settings shows how to turn it back on
- [ ] Profile picture: Memoji or Emoji opens the emoji keyboard, and a Memoji sticker, a sticker of your own, and a plain emoji each land on the colour; Take a Photo uses the front camera and opens framed on your face; Create an Image shows where Apple Intelligence is on; the saved picture is on another member's iPhone after a refresh
- [ ] Import: Camera reads a poster on a wall; sharing one photo from Photos, a new screenshot, and a file from Files or Mail to TV Box opens it in Import
- [ ] Spoiler shield: unwatched episodes' stills and synopses are blurred until tapped
- [ ] Shake to Report opens Report a Problem; closing it with words typed asks first
- [ ] Settings: Add Passkey offers the system sheet and won't make a second passkey on the same iPhone
- [ ] Sign Out stops pushes to this iPhone and leaves you signed in on the web
- [ ] Delete Account removes the account; signing in again with the same email finds no account
- [ ] Lock the app, open a sheet (Settings, say), leave the app: the app switcher shows the privacy cover over the sheet too
- [ ] With the lock on, tap a widget: after Face ID the app opens on that show

## Accessibility (hands-on)
- [ ] VoiceOver: walk every screen above; every control says what it is and does, Home's cards and the Diary read "Season 2, Episode 3" rather than "S2, E3", the Ratings chart reads "4.5 stars, 3 shows", and Undo is announced
- [ ] Largest text size (Accessibility > Larger Text): nothing is cut off except where iOS truncates its own large titles; long-press the Up Next bar to see the Large Content Viewer
- [ ] Increased Contrast, Reduce Transparency, and Reduce Motion each look right in light and dark mode

## Performance (with Instruments, on the Mac)
- [ ] App Launch template: cold launch to Home in well under a second on a recent iPhone
- [ ] Animation Hitches template: swipe the Now Watching carousel, scroll Search's grid, Show Detail, Profile, and Members, and drag across the Ratings chart; there should be no hitches at 120 Hz
- [ ] Allocations: browse 50+ posters; memory settles rather than climbing
- [ ] Network: typing a search sends one request after you pause, and a newer query cancels the older request
