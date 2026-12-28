import Foundation

/// What a member's Home and Profile last read, kept on the device so the next launch draws them at once while the server is read.
public nonisolated struct LibrarySnapshot: Codable, Equatable, Sendable {
    public var ratings: [ShowRating] = []
    public var watchlist: [WatchlistItem] = []
    public var started: [ShowStarted] = []
    public var dismissed: [ShowDismissed] = []
    public var dropped: [ShowDropped] = []
    public var rewatches: [ShowRewatch] = []
    public var summaries: [ShowWatchSummary] = []
    public var lists: [ShowListSummary] = []
    public var following: [Follow] = []
    public var followers: [Follow] = []
    /// Nil in a snapshot an older version of the app kept.
    public var seasonRatings: [SeasonRating]?
    /// The diary's dated episodes and its undated shows, which Profile reads beside the library.
    public var dated: [EpisodeWatched] = []
    public var undated: [UndatedShowWatchSummary] = []
    /// The activity Watch Time compares with for each show, by the show's id; nil in a snapshot an older version kept.
    public var activityMatches: [Int: String]?

    public init() {}
}
