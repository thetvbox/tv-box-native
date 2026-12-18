import Foundation

/// Which tracker a history file came from.
public nonisolated enum HistorySource: Equatable, Sendable {
    case tvTime
    case trakt

    /// The tracker's own name, the same in every language.
    public var name: String {
        switch self {
        case .tvTime: "TV Time"
        case .trakt: "Trakt"
        }
    }
}

/// How another tracker named a show: TMDB's id when it kept one, TVDB's when it kept that, and always its title.
public nonisolated struct ImportedShowID: Hashable, Sendable {
    public let tmdb: Int?
    public let tvdb: Int?
    public let title: String

    public init(tmdb: Int?, tvdb: Int?, title: String) {
        self.tmdb = tmdb
        self.tvdb = tvdb
        self.title = title
    }
}

/// One episode another tracker says was watched, with when, or nil when it doesn't truly know.
public nonisolated struct ImportedEpisode: Equatable, Sendable {
    public let show: ImportedShowID
    public let season: Int
    public let episode: Int
    public let watchedAt: Date?
    public let runtimeMinutes: Int?

    public init(show: ImportedShowID, season: Int, episode: Int, watchedAt: Date?, runtimeMinutes: Int?) {
        self.show = show
        self.season = season
        self.episode = episode
        self.watchedAt = watchedAt
        self.runtimeMinutes = runtimeMinutes
    }
}

/// A show's episodes from a history file, each once, with the earliest date any watch of it had.
public nonisolated struct ImportedShow: Equatable, Sendable {
    public let id: ImportedShowID
    public let episodes: [ImportedEpisode]
}

/// Everything a history file holds, grouped by show in the order shows first appear.
public nonisolated struct ImportedHistory: Equatable, Sendable {
    public let source: HistorySource
    public let shows: [ImportedShow]

    /// Groups watches by show and keeps one per episode, the first dated watch, so rewatches and repeats don't count twice.
    public init(source: HistorySource, watches: [ImportedEpisode]) {
        self.source = source
        var order: [ImportedShowID] = []
        var byShow: [ImportedShowID: [EpisodeSlot: ImportedEpisode]] = [:]
        for watch in watches where watch.season > 0 && watch.episode > 0 {
            if byShow[watch.show] == nil { order.append(watch.show) }
            let slot = EpisodeSlot(season: watch.season, episode: watch.episode)
            if let kept = byShow[watch.show]?[slot], !Self.isEarlier(watch, than: kept) { continue }
            byShow[watch.show, default: [:]][slot] = watch
        }
        shows = order.map { id in
            let episodes = (byShow[id] ?? [:]).values.sorted { ($0.season, $0.episode) < ($1.season, $1.episode) }
            return ImportedShow(id: id, episodes: episodes)
        }
    }

    public var episodeCount: Int {
        shows.reduce(0) { $0 + $1.episodes.count }
    }

    /// A dated watch beats an undated one, and an earlier date beats a later one.
    private static func isEarlier(_ watch: ImportedEpisode, than kept: ImportedEpisode) -> Bool {
        guard let date = watch.watchedAt else { return false }
        guard let keptDate = kept.watchedAt else { return true }
        return date < keptDate
    }
}

private nonisolated struct EpisodeSlot: Hashable {
    let season: Int
    let episode: Int
}
