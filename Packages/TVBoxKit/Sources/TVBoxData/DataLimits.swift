import Foundation

/// Fetch sizes shared by the repositories.
public nonisolated enum DataLimits {
    public static let postgrestMaxRowsPerRequest = 1_000
    /// How many reads to one service run at once, so a long library doesn't flood TMDB or the radio.
    public static let concurrentRequests = 6
    /// Year, month, and day in a calendar date such as "2026-12-05".
    static let calendarDateParts = 3
    /// Owners' names that some services carry and others leave off, such as Amazon in "Amazon Prime Video".
    static let serviceNamePrefixes = ["amazon", "hbo"]
    public static let activityFetch = 20_000
    /// Shows whose episodes are read in one request, few enough to keep its address short.
    static let showsPerEpisodeRequest = 60
    public static let groupActivityFetch = 500
    /// Episodes per call when importing history, small enough for one request and large enough to be quick.
    static let episodesPerImportRequest = 500
    /// How long the app reuses the streaming guide's answers; the server refreshes its own copy twice a day.
    public static let streamingGuideSeconds = 10_800
    public static let undoSeconds = 8
    public static let undoSecondsWithMoreTime = 20
    public static let listCoverCount = 4
    public static let episodesPerDeleteRequest = 50
    public static let scatteredEpisodeListing = 4
    public static let firstValidDatePart = 1
    public static let seasonSplitMinimumParts = 2
    public static let seasonSplitIDMultiplier = 100
    public static let seasonSplitCacheSeconds: TimeInterval = 300
    public static let discoverPageCount = 2
    public static let specialsSeason = 0
    public static let newEpisodeWindowDays = 7
    public static let ratingStep = 0.5
    public static let maximumRating = 5.0
    public static let minutesPerHour = 60
    public static let secondsPerMinute = 60
    /// How many ratings make something well known, so the people in it are too.
    static let wellKnownVotes = 100
    /// How many digits of a date like "2026-12-05" are its year.
    public static let yearDigits = 4
}
