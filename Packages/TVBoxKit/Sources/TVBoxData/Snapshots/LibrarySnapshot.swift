import Foundation

/// Everything a member's Home and Profile last read, kept on the device so the next launch draws them at once while
/// they read the server again: statuses, ratings, watch totals, rewatches, lists, follows, and the diary's rows.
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
    /// The diary's dated episodes and its undated shows, which Profile reads beside the library.
    public var dated: [EpisodeWatched] = []
    public var undated: [UndatedShowWatchSummary] = []

    public init() {}
}
