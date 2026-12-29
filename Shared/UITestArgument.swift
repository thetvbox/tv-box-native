/// The launch arguments that set the offline app up for one UI test, read by the app and passed by the tests.
nonisolated enum UITestArgument {
    static let darkAppearance = "-uitest-dark-appearance"
    /// Has Grace rate Andor soon after Activity starts listening, as a live change.
    static let liveActivity = "-uitest-live-activity"
    /// The system shows a friend's rating as a notification a moment after launch, for a UI test to tap.
    static let localPush = "-uitest-local-push"
    /// With the local push, sends the weekly digest instead of a friend's rating.
    static let localDigest = "-uitest-local-digest"
    /// With the local push, sends this phone's own alert about a new episode instead.
    static let localEpisode = "-uitest-local-episode"
    /// Keeps backgrounds and placeholders moving, which UI tests otherwise hold still for steady screenshots.
    static let motion = "-uitest-motion"
    /// Keeps UIKit's transition animations, which other tests skip.
    static let transitions = "-uitest-transitions"
    /// Makes the next finished show the one that earns a rating request.
    static let rating = "-uitest-rating"
    /// Notifications on quiet delivery, as for someone who answered iOS's prompt once and wasn't asked again.
    static let quietPush = "-uitest-quiet-push"
    static let hideSpoilers = "-uitest-hide-spoilers"
    /// Turns on a stand-in for Apple Intelligence in Search: every search the app can't place reads as dramas.
    static let intelligence = "-uitest-intelligence"
    /// A device with no passcode, Face ID, or Touch ID, where App Lock can't be turned on.
    static let noPasscode = "-uitest-no-passcode"
    /// Somewhere the law has apps check age through Apple, with an adult answering.
    static let ageCheck = "-uitest-age-check"
    /// Somewhere the law has apps check age through Apple, with someone under 18 answering.
    static let minor = "-uitest-minor"
    /// Real show details and artwork from TMDB beside the seeded library and friends, for App Store screenshots.
    static let liveCatalog = "-uitest-live-catalog"
    /// Shows waiting on a dated episode and an undated one, one announced with none, and one a season behind what's airing.
    static let airing = "-uitest-airing"
    /// An earlier year's episodes and a long show logged without dates.
    static let watchYears = "-uitest-watch-years"
    /// Real shows with an episode on the way, for the App Store's screenshots.
    static let airingNow = "-uitest-airing-now"
    /// Real shows, finished one after another through the year, for the App Store's screenshots.
    static let fullYear = "-uitest-full-year"
    /// Puts a copied list and a copied screenshot on the pasteboard, for Paste.
    static let importPaste = "-uitest-import-paste"
    /// Puts a friend's invitation on the pasteboard, as the website does on the way to the App Store.
    static let invited = "-uitest-invited"
    /// Gives Year in Review a finished show, hours, and an earlier year.
    static let recap = "-uitest-recap"
    /// Gives Ada ten thousand episodes over two hundred shows, as big a library as the group's busiest member's.
    static let heavy = "-uitest-heavy"
    /// Gives the signed-in member as many too, and forty shows partway through.
    static let heavyMine = "-uitest-heavy-mine"
    /// Follows Ada as well as Grace, so Activity has two people in it.
    static let friends = "-uitest-friends"
    /// Follows Ada, Linus, and Katherine as well as Grace, more than Watching Now fits across an iPhone.
    static let crowd = "-uitest-crowd"
    /// Katherine asks to follow, and Linus has been asked; with the local push, it's her request that arrives.
    static let requests = "-uitest-requests"
    /// Gives the group's members profile pictures.
    static let pictures = "-uitest-pictures"
    /// Answers the photo picker with a picture.
    static let picture = "-uitest-picture"
    /// Followed by the bundled picture Search's camera sees.
    static let camera = "-uitest-camera"
    /// Followed by the bundled file the Files picker hands Import, as UI tests can't answer the system's sheet.
    static let importFile = "-uitest-import-file"
    /// Followed by the day Profile is drawn for, to test Year in Review in and out of its season.
    static let today = "-uitest-today"
}
