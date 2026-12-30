# On-device checklist

What the Simulator can't prove. Run it on a real iPhone, with a TestFlight build or a debug build signed to your team. Tick each line, and write down anything that looks or feels off. A screenshot or screen recording helps.

## Before you start
- [ ] Install the build afresh: delete the app first, so iOS asks every permission question again
- [ ] Have a second Apple device or iCloud Keychain with a saved TV Box passkey
- [ ] Turn on Settings > Accessibility > Touch > Vibration and System Haptics, so you feel every haptic

## Sign-in
- [ ] On first launch with a passkey saved, the system passkey sheet offers it on its own; one Face ID glance signs you in
- [ ] Cancelling that sheet leaves the welcome screen calm, with no error
- [ ] Sign in with Apple works, both first time and returning, with your email shared and with it hidden
- [ ] A first sign-in opens Create Account with a username already filled in when Apple shares your name, and a birthday finishes it
- [ ] Continue with Email: the code from Mail or Messages fills itself above the keyboard and signs in on the sixth digit
- [ ] A wrong code clears the field with an error haptic
- [ ] The welcome glow drifts slowly; with Reduce Motion on, it holds still
- [ ] `https://thetvbox.github.io/.well-known/apple-app-site-association` is live, isn't a redirect, and lists `YN93575Y2Z.com.thetvbox.ios` under `webcredentials`; without it, passkeys fail everywhere
- [ ] Where the law asks for it, Apple's age range prompt appears once and an answer under 18 closes the door

## Notifications
- [ ] A new account sees no notification popup until it adds a show, asks to follow someone, or is asked; then iOS's own appears, never an in-app button first
- [ ] Allow it, then from the web app do something that notifies you (a follow, say): the push arrives with the app closed, the app icon badge counts it, and tapping it opens the notifications list
- [ ] Opening the list clears the badge
- [ ] Settings > Notifications shows the status and links to iOS Settings; iOS Settings > TV Box > Notifications links back into the app

## App lock
- [ ] Turn on Require Face ID in Settings; leave the app, come back: Face ID unlocks it with a success haptic
- [ ] In the app switcher, the app shows the privacy cover, not your shows
- [ ] Fail Face ID: the device passcode works as a fallback

## Home
- [ ] Each tile says how far you are in words, over a tick per episode, with its service's logo
- [ ] Long-press a tile: mark the next episode, set another day, play it in its service, or take the show off, each with Undo
- [ ] New Season shows until the season is started, and New Episode only for a show airing now
- [ ] Airing Soon's calendar button opens Apple's own event sheet, and asks for no permission
- [ ] Long-press a show on the Watchlist shelf: Start Watching moves it to Continue Watching with its first episode
- [ ] Pull to refresh works; leave the app for 10 minutes and come back: Home refreshes quietly
- [ ] Marking an episode on a show's page changes Home's tile by the time you go back

## Search
- [ ] Tapping the search field shows recent searches, services, and genres, and Try Searching For where Apple Intelligence is on
- [ ] A name finds the person and who they played; "feel good shows on Netflix" and a plot in your own words find shows, with what was understood as chips
- [ ] Results come in about a third of a second after you stop typing, and never flash an older query's results
- [ ] The filter sheet keeps a row of what's left in view, and its counts follow your picks
- [ ] The camera in the field asks once, sees upright both ways round, finds a poster by itself, its light works, a picked photo is read, and with the camera off in Settings it shows how to turn it back on
- [ ] A poster zooms into its show, and swiping back zooms out to it

## Show Detail
- [ ] A show you haven't started leads with Start Watching; tapping it turns the same spot into Watch and Mark Watched, and Undo puts it back
- [ ] The service's logo and Watch open the service's app on the show, not its front page
- [ ] The bookmark fills with a haptic; a show that isn't out yet leads with Add to Watchlist
- [ ] Pulling down stretches the artwork; the title appears in the bar once it scrolls away
- [ ] Swipe actions and the long-press menu on episodes work; the rating control rates by half a star with a haptic
- [ ] IMDb and Rotten Tomatoes open inside the app, and Share opens the system share sheet
- [ ] Catch Me Up writes a recap with Apple Intelligence on a supported iPhone, and says why when it can't

## Profile
- [ ] The header shows your picture, name, @username, and follower counts; Followers and Following open their lists
- [ ] Diary, Shows Rated, Finished, and Watch Time each open their page, and tapping a bar reads it with a haptic
- [ ] The Diary groups by day (Today, Yesterday, then the date), and each row opens its show
- [ ] Finished: every order works, and the filter sheet narrows them
- [ ] Swipe a watchlist show right to start it or left to remove it, and a dropped show to pick it back up; Undo puts each back
- [ ] New List asks for a name in a system alert, and the list appears with its count

## Your picture
- [ ] Choose a Photo and Take a Photo (the front camera) open framed on your face, and it can be dragged and pinched
- [ ] Memoji or Emoji opens the emoji keyboard; a Memoji sticker, a sticker of your own, and a plain emoji each land on the colour
- [ ] Create an Image slides up at once, also the second time, and what you make comes back into the circle; it's missing where the iPhone has no Apple Intelligence
- [ ] The saved picture shows on another member's iPhone after a refresh

## Looking around
- [ ] Delete the app and install it: it opens on Home with popular shows, and no account is asked for until something needs one
- [ ] Start a show, sign up from the sheet, and that show is already picked; Home then has it, without tapping it twice
- [ ] Already Partway Through? on that show's card marks what came before the episode you choose, and Undo takes it back

## People
With two accounts on two iPhones:
- [ ] Add Friends, from Profile, lists nobody until two letters are typed, then finds a name or username
- [ ] Follow turns into Requested; the other iPhone gets a push whose Accept and Decline work without opening the app
- [ ] Accepting offers Follow Back; declining tells nobody
- [ ] A profile you aren't let into shows a lock and two counts, and no shows
- [ ] Scanning the Invite Friends code with the Camera app, and opening an invite link from Messages, open the profile in TV Box
- [ ] Remove a follower, and block someone: each stops seeing what you watch at once
- [ ] Settings › Who Sees What You Watch: Anyone on TV Box lets a stranger in without asking, and turning off Let People Find Me takes you out of Add Friends

## What's New and Credits
- [ ] After updating from a build with older notes, What's New appears once and Continue closes it; a fresh install doesn't show it
- [ ] Settings › About opens What's New and Credits, and each credit opens its website

## System features
- [ ] Widgets: Home Screen small, medium, and large, and the Lock Screen widgets show Up Next with posters; the check on a widget marks the episode without opening the app; nothing overflows at the largest text size
- [ ] Control Center and the Action button: the TV Box control opens Up Next, and updates after you mark an episode in the app
- [ ] Siri: "What's next in TV Box" and "Log the next episode in TV Box" answer in full words ("season 2, episode 5") and show the short code
- [ ] Spotlight finds your shows; signing out removes them
- [ ] Pushes: a rating push shows the poster; Follow Back and Add to Watchlist work from the notification without opening the app; a friend's reaction arrives once
- [ ] The Sunday recap arrives and opens Activity
- [ ] Handoff: a show open on the iPhone appears on the Mac or iPad, and opening it there lands on the same show
- [ ] Activity: Watching Now has each friend once with a poster cut off at the edge when there are more; a friend's card shows three things and Show More opens the rest
- [ ] Home, Activity, Profile, and Search each open with their name large at the top left, buttons at the right
- [ ] Activity updates live when a friend marks an episode on the web
- [ ] Year in Review plays through, and its share card shows your year; its card is on Profile only in December and January, and Settings and Watch Time open it any day
- [ ] Import: Camera reads a poster on a wall; sharing one photo from Photos, a new screenshot, and a file from Files or Mail to TV Box opens it in Import
- [ ] Spoiler shield: unwatched episodes' stills and synopses are blurred until tapped
- [ ] Shake to Report opens Report a Problem; closing it with words typed asks first
- [ ] Settings › Passkeys lists yours with the app that keeps it. Adding one offers the system sheet and won't make a second on the same iPhone; removing one takes it out of the Passwords app too (iOS 26 and later)
- [ ] Edit Profile: a new username shows on Profile at once, a link with the old one still opens your profile, and the Passwords app shows the new one
- [ ] Sign Out stops pushes to this iPhone and leaves you signed in on the web
- [ ] Delete Account removes the account; signing in again with the same email finds no account
- [ ] Lock the app, open a sheet (Settings, say), leave the app: the app switcher shows the privacy cover over the sheet too
- [ ] With the lock on, tap a widget: after Face ID the app opens on that show

## Accessibility (hands-on)
- [ ] VoiceOver: walk every screen above; every control says what it is and does, Home's tiles and the Diary read "Season 2, Episode 3" rather than "S2, E3", a rating bar reads "4.5 stars, 3 shows", and Undo is announced
- [ ] Largest text size (Accessibility > Larger Text): nothing is cut off except where iOS truncates its own large titles; long-press a tab to see the Large Content Viewer
- [ ] Increased Contrast, Reduce Transparency, and Reduce Motion each look right in light and dark mode

## Performance (with Instruments, on the Mac)
- [ ] App Launch template: cold launch to Home in well under a second on a recent iPhone
- [ ] Animation Hitches template: scroll Home, Search's grid, Show Detail, Profile, and Members, and tap along Watch Time's bars; there should be no hitches at 120 Hz
- [ ] Allocations: browse 50+ posters; memory settles rather than climbing
- [ ] Network: typing a search sends one request after you pause, and a newer query cancels the older request
