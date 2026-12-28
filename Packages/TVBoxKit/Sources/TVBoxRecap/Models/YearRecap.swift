import Foundation
import TVBoxData

/// One calendar year of a member's TV: what they watched, finished, rated, and went back to.
public nonisolated struct YearRecap: Equatable, Sendable {
    public let year: Int
    /// Shows whose last episode was watched this year, the latest finish first.
    public let finished: [ShowActivity]
    /// The shows rated in the year, highest first and the latest first within a score.
    public let ratings: [ShowRating]
    /// The shows that took the most time this year.
    public let topShows: [RecapShow]
    /// How many different shows had an episode watched this year.
    public let showsWatched: Int
    /// Episodes watched in each month, January first.
    public let episodesByMonth: [Int]
    /// How long those episodes ran in each month, January first.
    public let minutesByMonth: [Int]
    /// The shows gone back to, the most rewatched first.
    public let rewatches: [RecapShow]

    public init(
        year: Int,
        finished: [ShowActivity],
        ratings: [ShowRating],
        topShows: [RecapShow],
        showsWatched: Int,
        episodesByMonth: [Int],
        minutesByMonth: [Int],
        rewatches: [RecapShow]
    ) {
        self.year = year
        self.finished = finished
        self.ratings = ratings
        self.topShows = topShows
        self.showsWatched = showsWatched
        self.episodesByMonth = episodesByMonth
        self.minutesByMonth = minutesByMonth
        self.rewatches = rewatches
    }

    public var episodesWatched: Int {
        episodesByMonth.reduce(0, +)
    }

    public var minutesWatched: Int {
        minutesByMonth.reduce(0, +)
    }

    public var rewatchCount: Int {
        rewatches.reduce(0) { $0 + $1.count }
    }

    public var hoursWatched: Int {
        WatchHours.rounded(minutes: minutesWatched)
    }

    public var averageRating: Double? {
        RatedShows.average(of: ratings.map(\.rating))
    }

    public var topRated: ShowRating? {
        ratings.first
    }

    /// What each month's bar stands for: the time watched, as in Watch Time, or episodes when none say how long they ran.
    public var monthTotals: [Int] {
        minutesWatched > 0 ? minutesByMonth : episodesByMonth
    }

    /// The month with the most watched, 1 for January; the earlier month wins a tie, and nil when nothing was watched.
    public var busiestMonth: Int? {
        guard let most = monthTotals.max(), most > 0 else { return nil }
        return monthTotals.firstIndex(of: most).map { $0 + 1 }
    }
}
