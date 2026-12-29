import Foundation

/// Limits and sizes shared across the data layer.
public nonisolated enum DataLimits {
    static let postgrestMaxRowsPerRequest = 1_000
    /// How many reads to one service run at once, so a long library doesn't flood TMDB or the radio.
    public static let concurrentRequests = 6
    /// Owners' names that some services carry and others leave off, such as Amazon in "Amazon Prime Video".
    static let serviceNamePrefixes = ["amazon", "hbo"]
    public static let activityFetch = 20_000
    /// Shows named in one request, few enough to keep its address short.
    static let showsPerRequest = 60
    /// Members named in one request; their ids are longer than a show's.
    static let membersPerRequest = 50
    public static let groupActivityFetch = 500
    /// Episodes per call when importing history, small enough for one request and large enough to be quick.
    static let episodesPerImportRequest = 500
    /// How long the app reuses the streaming guide's answers; the server refreshes its own copy twice a day.
    public static let streamingGuideSeconds = 10_800
    /// How long one page's read of the library will do for the next, such as Profile opened right after Home.
    static let recentReadSeconds = 30
    public static let undoSeconds = 8
    public static let undoSecondsWithMoreTime = 20
    public static let listCoverCount = 4
    static let episodesPerDeleteRequest = 50
    static let scatteredEpisodeListing = 4
    static let firstValidDatePart = 1
    static let seasonSplitMinimumParts = 2
    static let seasonSplitIDMultiplier = 100
    static let seasonSplitCacheSeconds: TimeInterval = 300
    static let discoverPageCount = 2
    public static let specialsSeason = 0
    static let newEpisodeWindowDays = 7
    /// How far apart two sites' dates for one release fall, such as a streamer's Friday and its channel's Sunday.
    static let sameReleaseDays = 3
    /// How far apart they can be and still be about the same episode, when no names say otherwise.
    static let sameEpisodeDays = 14
    public static let ratingStep = 0.5
    /// How often, and how many times, someone leaving a page checks that the sheets over it have closed: two seconds at most.
    static let sheetClosingCheck: Duration = .milliseconds(sheetClosingMilliseconds)
    private static let sheetClosingMilliseconds = 50
    static let sheetClosingChecks = 40
    public static let maximumRating = 5.0
    public static let secondsPerMinute = 60
    public static let secondsPerDay: TimeInterval = 86_400
    public static let monthsPerYear = 12
    /// How many ratings make something well known, so the people in it are too.
    static let wellKnownVotes = 100
    /// How many digits of a date like "2026-12-05" are its year.
    static let yearDigits = 4
}
