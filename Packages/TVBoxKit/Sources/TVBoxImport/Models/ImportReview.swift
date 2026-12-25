import Foundation
import TVBoxData

/// What an import will add, shown before anything is saved: shows with episodes, shows only named, and names to look for.
public nonisolated struct ImportReview: Equatable, Sendable {
    public let source: HistorySource
    /// Shows with episodes to add.
    public let shows: [ReviewedShow]
    /// Shows that were named with no episodes, such as a poster or titles in a screenshot, until the member says how much they've seen.
    public let undecided: [ReviewedShow]
    /// Shows to save to the watchlist.
    public let forLater: [ReviewedShow]
    public let missing: [MissingShow]
    /// How many rows of a file were left out for not being TV, such as movies.
    public let leftOut: Int

    public init(source: HistorySource, shows: [ReviewedShow], missing: [MissingShow], leftOut: Int = 0) {
        self.source = source
        self.shows = shows.filter { !$0.episodes.isEmpty }
        undecided = shows.filter(\.isUndecided)
        forLater = shows.filter(\.isForLater)
        self.missing = missing
        self.leftOut = leftOut
    }

    private var all: [ReviewedShow] {
        shows + undecided + forLater
    }

    public var isEmpty: Bool {
        all.isEmpty && missing.isEmpty
    }

    /// The show when it's the only one, brought by name or by its poster, so it can have the whole screen.
    public var only: ReviewedShow? {
        guard all.count == 1, missing.isEmpty, let show = all.first else { return nil }
        return show.claims.allSatisfy { $0.span == .unspecified } && source == .document ? show : nil
    }

    /// True once there's something to save.
    public var isReady: Bool {
        !shows.isEmpty || !forLater.isEmpty
    }

    /// One show wherever it stands in the review, for a page about it alone.
    public func show(_ id: Int) -> ReviewedShow? {
        all.first { $0.id == id }
    }

    public var episodeCount: Int {
        shows.reduce(0) { $0 + $1.episodes.count }
    }

    /// Episodes coming in without a date, which need one picked or Date Unknown.
    public var undatedCount: Int {
        shows.reduce(0) { $0 + $1.undatedCount }
    }

    /// The review with one show replaced, such as after picking another match or choosing its seasons.
    func replacing(_ id: Int, with show: ReviewedShow) -> ImportReview {
        with(ClaimResolver.merged(all.map { $0.id == id ? show : $0 }))
    }

    /// The review without a show the member took out.
    func removing(_ id: Int) -> ImportReview {
        with(all.filter { $0.id != id })
    }

    /// The review with a show the member found by hand, in place of the name it stands for.
    func adding(_ show: ReviewedShow, for name: MissingShow?) -> ImportReview {
        with(ClaimResolver.merged(all + [show]), missing: missing.filter { $0.id != name?.id })
    }

    private func with(_ shows: [ReviewedShow], missing: [MissingShow]? = nil) -> ImportReview {
        ImportReview(source: source, shows: shows, missing: missing ?? self.missing, leftOut: leftOut)
    }

    /// The rows to save, each dated, or on the day the member picked, or marked as watched on a day nobody knows.
    func rows(userID: UUID, undated: UndatedChoice) -> [EpisodeWatched] {
        shows.flatMap { reviewed in
            reviewed.episodes.map { episode in
                let date = episode.watchedAt ?? undated.day
                return EpisodeWatched.draft(
                    userID: userID,
                    show: reviewed.show,
                    totalEpisodes: reviewed.totalEpisodes,
                    episode: EpisodeInfo(
                        key: EpisodeKey(season: episode.season, episode: episode.episode), name: nil, runtimeMinutes: episode.runtimeMinutes
                    ),
                    at: date ?? EpisodeWatched.unknownDate,
                    dateUnknown: date == nil
                )
            }
        }
    }
}

/// What episodes without a date are saved as: a day the member picks, or Date Unknown.
public nonisolated enum UndatedChoice: Equatable, Sendable {
    case dateUnknown
    case day(Date)

    var day: Date? {
        if case let .day(date) = self { date } else { nil }
    }
}
