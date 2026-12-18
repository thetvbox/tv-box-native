import Foundation
import TVBoxData

/// A show found on TMDB and how many of its episodes the file brings, with how many of them have no date.
public nonisolated struct ReviewedShow: Identifiable, Equatable, Sendable {
    public let show: ShowRef
    public let totalEpisodes: Int?
    public let episodes: [ImportedEpisode]

    public init(show: ShowRef, totalEpisodes: Int?, episodes: [ImportedEpisode]) {
        self.show = show
        self.totalEpisodes = totalEpisodes
        self.episodes = episodes
    }

    public var id: Int { show.id }

    public var undatedCount: Int {
        episodes.count { $0.watchedAt == nil }
    }
}

/// What an import will add, shown before anything is saved: the shows found, and the titles TMDB didn't know.
public nonisolated struct ImportReview: Equatable, Sendable {
    public let source: HistorySource
    public let shows: [ReviewedShow]
    public let unmatched: [String]

    public init(source: HistorySource, shows: [ReviewedShow], unmatched: [String]) {
        self.source = source
        self.shows = shows
        self.unmatched = unmatched
    }

    /// Pairs each imported show with its match, folding shows that matched the same TMDB show into one.
    init(history: ImportedHistory, matches: [ImportedShowID: MatchedShow]) {
        var order: [Int] = []
        var merged: [Int: (match: MatchedShow, episodes: [ImportedEpisode])] = [:]
        var missing: [String] = []
        for imported in history.shows {
            guard let match = matches[imported.id] else {
                missing.append(imported.id.title)
                continue
            }
            if merged[match.show.id] == nil { order.append(match.show.id) }
            merged[match.show.id, default: (match, [])].episodes += imported.episodes
        }
        let shows = order.compactMap { id in
            merged[id].map { ReviewedShow(show: $0.match.show, totalEpisodes: $0.match.totalEpisodes, episodes: $0.episodes) }
        }
        self.init(source: history.source, shows: shows, unmatched: missing)
    }

    public var episodeCount: Int {
        shows.reduce(0) { $0 + $1.episodes.count }
    }

    /// The rows to save for a member, each dated or marked as watched on a day nobody knows.
    func rows(userID: UUID) -> [EpisodeWatched] {
        shows.flatMap { reviewed in
            reviewed.episodes.map { episode in
                EpisodeWatched.draft(
                    userID: userID,
                    show: reviewed.show,
                    totalEpisodes: reviewed.totalEpisodes,
                    episode: EpisodeInfo(
                        key: EpisodeKey(season: episode.season, episode: episode.episode), name: nil, runtimeMinutes: episode.runtimeMinutes
                    ),
                    at: episode.watchedAt ?? EpisodeWatched.unknownDate,
                    dateUnknown: episode.watchedAt == nil
                )
            }
        }
    }
}
