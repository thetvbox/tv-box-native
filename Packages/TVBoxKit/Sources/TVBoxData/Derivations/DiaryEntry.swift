import Foundation

public nonisolated enum DiaryEntryKind: Sendable {
    case watched, rated, rewatched
}

/// Which episodes a diary entry covers, kept structured so views can format and localize it.
public nonisolated enum DiaryEpisodes: Equatable, Sendable {
    case none
    case single(EpisodeKey, name: String?)
    case range(season: Int, first: Int, last: Int)
    case scattered(season: Int, episodes: [Int])
    case seasons(first: Int, last: Int)
}

/// One line of a user's diary: episodes watched on a day, a rating, or a rewatch.
public nonisolated struct DiaryEntry: Identifiable, Equatable, Sendable {
    public let id: String
    public let kind: DiaryEntryKind
    public let showID: Int
    public let showName: String
    public let showPosterPath: String?
    public let at: Date?
    public internal(set) var rating: Double?
    public let episodeCount: Int?
    public let episodes: DiaryEpisodes

    init(
        id: String,
        kind: DiaryEntryKind,
        show: ShowRef,
        at: Date?,
        rating: Double? = nil,
        episodeCount: Int? = nil,
        episodes: DiaryEpisodes = .none
    ) {
        self.id = id
        self.kind = kind
        showID = show.id
        showName = show.name
        showPosterPath = show.posterPath
        self.at = at
        self.rating = rating
        self.episodeCount = episodeCount
        self.episodes = episodes
    }
}
