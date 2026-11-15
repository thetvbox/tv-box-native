import Foundation
import TVBoxData

/// One calendar year of a member's TV: what they watched, finished, rated, and went back to.
public nonisolated struct YearRecap: Equatable, Sendable {
    public let year: Int
    /// Shows whose last episode was watched this year, the latest finish first.
    public let finished: [ShowActivity]
    /// The year's ratings, highest first and the latest first within a score.
    public let ratings: [ShowRating]
    /// The shows with the most episodes watched this year.
    public let topShows: [RecapShow]
    /// How many different shows had an episode watched this year.
    public let showsWatched: Int
    /// Episodes watched in each month, January first.
    public let episodesByMonth: [Int]
    public let minutesWatched: Int
    /// The shows gone back to, the most rewatched first.
    public let rewatches: [RecapShow]

    public init(
        year: Int,
        finished: [ShowActivity],
        ratings: [ShowRating],
        topShows: [RecapShow],
        showsWatched: Int,
        episodesByMonth: [Int],
        minutesWatched: Int,
        rewatches: [RecapShow]
    ) {
        self.year = year
        self.finished = finished
        self.ratings = ratings
        self.topShows = topShows
        self.showsWatched = showsWatched
        self.episodesByMonth = episodesByMonth
        self.minutesWatched = minutesWatched
        self.rewatches = rewatches
    }

    public var episodesWatched: Int {
        episodesByMonth.reduce(0, +)
    }

    public var rewatchCount: Int {
        rewatches.reduce(0) { $0 + $1.count }
    }

    /// Whole hours, rounded to the nearest.
    public var hoursWatched: Int {
        Int((Double(minutesWatched) / Double(DataLimits.minutesPerHour)).rounded())
    }

    public var averageRating: Double? {
        ratings.isEmpty ? nil : ratings.map(\.rating).reduce(0, +) / Double(ratings.count)
    }

    public var topRated: ShowRating? {
        ratings.first
    }

    /// The month with the most episodes, 1 for January; the earlier month wins a tie, and nil when nothing was watched.
    public var busiestMonth: Int? {
        guard let most = episodesByMonth.max(), most > 0 else { return nil }
        return episodesByMonth.firstIndex(of: most).map { $0 + 1 }
    }
}
