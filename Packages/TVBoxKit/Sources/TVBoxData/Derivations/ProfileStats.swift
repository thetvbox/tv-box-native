import Foundation

/// The headline numbers of a member's profile.
public nonisolated struct ProfileStats: Equatable, Sendable {
    public let showsRated: Int
    public let episodesWatched: Int

    /// Counts ratings and every watched episode from the per-show watch totals; Watch Time adds up the hours.
    public init(ratings: [ShowRating], summaries: [ShowWatchSummary]) {
        showsRated = ratings.count
        episodesWatched = summaries.reduce(0) { $0 + $1.watchedCount }
    }
}

/// One half-star step of the rating histogram and the shows rated at it.
public nonisolated struct RatingBucket: Identifiable, Equatable, Sendable {
    public let rating: Double
    public let shows: [ShowRating]

    public var id: Double { rating }
}

/// How a member's ratings spread across the half-star steps.
public nonisolated struct RatingDistribution: Equatable, Sendable {
    public let buckets: [RatingBucket]
    /// The steps that hold at least one show.
    public let filled: [RatingBucket]
    public let average: Double?

    /// Every step from half a star to five, each with its shows, newest rating first.
    public init(ratings: [ShowRating]) {
        let steps = Int(DataLimits.maximumRating / DataLimits.ratingStep)
        let byRating = Dictionary(grouping: ratings, by: \.rating)
        buckets = (1...steps).map { step in
            let rating = Double(step) * DataLimits.ratingStep
            return RatingBucket(rating: rating, shows: (byRating[rating] ?? []).sorted { $0.ratedAt > $1.ratedAt })
        }
        filled = buckets.filter { !$0.shows.isEmpty }
        average = ratings.isEmpty ? nil : ratings.reduce(0) { $0 + $1.rating } / Double(ratings.count)
    }

    public var isEmpty: Bool {
        average == nil
    }
}
