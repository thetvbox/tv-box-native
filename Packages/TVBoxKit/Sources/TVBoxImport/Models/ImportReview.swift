import Foundation
import TVBoxData

/// A show found on TMDB and the episodes coming in for it, with other shows its name could mean when the match isn't clear.
public nonisolated struct ReviewedShow: Identifiable, Equatable, Sendable {
    public let show: ShowRef
    public let totalEpisodes: Int?
    public let episodes: [ImportedEpisode]
    /// Other shows the name could mean, best first; empty when the match is clear.
    public let alternatives: [ShowRef]
    /// True when TMDB had more than one show by this name, or none exactly, so it's worth a look.
    public let isUncertain: Bool
    /// What was read for it, kept so it can be read again as another show.
    let claims: [WatchClaim]

    // periphery:ignore - the review's preview in the app builds one
    public init(show: ShowRef, totalEpisodes: Int?, episodes: [ImportedEpisode], alternatives: [ShowRef] = []) {
        self.init(
            show: show, totalEpisodes: totalEpisodes, episodes: episodes, alternatives: alternatives,
            isUncertain: !alternatives.isEmpty, claims: []
        )
    }

    init(
        show: ShowRef, totalEpisodes: Int?, episodes: [ImportedEpisode], alternatives: [ShowRef], isUncertain: Bool, claims: [WatchClaim]
    ) {
        self.show = show
        self.totalEpisodes = totalEpisodes
        self.episodes = episodes
        self.alternatives = alternatives
        self.isUncertain = isUncertain
        self.claims = claims
    }

    public var id: Int { show.id }

    /// The same show with its match confirmed by the member.
    var confirmed: ReviewedShow {
        ReviewedShow(show: show, totalEpisodes: totalEpisodes, episodes: episodes, alternatives: [], isUncertain: false, claims: claims)
    }

    public var undatedCount: Int {
        episodes.count { $0.watchedAt == nil }
    }

    /// Two reads of the same show as one, each episode once with its earliest date.
    func adding(_ other: ReviewedShow) -> ReviewedShow {
        let id = ImportedShowID(tmdb: show.id, tvdb: nil, title: show.name)
        let watches = (episodes + other.episodes).map {
            ImportedEpisode(show: id, season: $0.season, episode: $0.episode, watchedAt: $0.watchedAt, runtimeMinutes: $0.runtimeMinutes)
        }
        let merged = ImportedHistory(source: .document, watches: watches).shows.first?.episodes ?? []
        let uncertain = isUncertain && other.isUncertain
        return ReviewedShow(show: show, totalEpisodes: totalEpisodes ?? other.totalEpisodes, episodes: merged,
                            alternatives: uncertain ? alternatives : [], isUncertain: uncertain, claims: claims + other.claims)
    }
}

/// What an import will add, shown before anything is saved: shows with episodes, shows only named, and names not found.
public nonisolated struct ImportReview: Equatable, Sendable {
    public let source: HistorySource
    /// Shows with episodes to add.
    public let shows: [ReviewedShow]
    /// Shows that were named with no episodes, such as titles in a screenshot; their episodes can be added in one tap.
    public let mentioned: [ReviewedShow]
    public let unmatched: [String]

    public init(source: HistorySource, shows: [ReviewedShow], unmatched: [String]) {
        self.source = source
        self.shows = shows.filter { !$0.episodes.isEmpty }
        mentioned = shows.filter(\.episodes.isEmpty)
        self.unmatched = unmatched
    }

    public var episodeCount: Int {
        shows.reduce(0) { $0 + $1.episodes.count }
    }

    /// Episodes coming in without a date, which need one picked or Date Unknown.
    public var undatedCount: Int {
        shows.reduce(0) { $0 + $1.undatedCount }
    }

    /// The review with one show replaced, such as after picking another match or adding every episode.
    func replacing(_ id: Int, with show: ReviewedShow) -> ImportReview {
        let all = (shows + mentioned).map { $0.id == id ? show : $0 }
        return ImportReview(source: source, shows: ClaimResolver.merged(all), unmatched: unmatched)
    }

    /// The review without a show the member took out.
    func removing(_ id: Int) -> ImportReview {
        ImportReview(source: source, shows: (shows + mentioned).filter { $0.id != id }, unmatched: unmatched)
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
