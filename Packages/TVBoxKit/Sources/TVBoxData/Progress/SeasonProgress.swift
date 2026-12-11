import Foundation

public nonisolated struct SeasonSegment: Equatable, Sendable {
    public let seasonNumber: Int
    public let watched: Int
    public let total: Int

    public init(seasonNumber: Int, watched: Int, total: Int) {
        self.seasonNumber = seasonNumber
        self.watched = watched
        self.total = total
    }

    /// How much of the season is watched, from 0 to 1.
    public var fraction: Double {
        total > 0 ? Double(watched) / Double(total) : 0
    }

    /// Every episode of the season is watched.
    public var isComplete: Bool {
        total > 0 && watched == total
    }
}

public nonisolated struct SeasonProgress: Equatable, Sendable {
    public let segments: [SeasonSegment]
    public let currentSeasonNumber: Int

    public init(segments: [SeasonSegment], currentSeasonNumber: Int) {
        self.segments = segments
        self.currentSeasonNumber = currentSeasonNumber
    }
}

/// Works out how far through each season of a show a user is.
public nonisolated enum SeasonProgressCalculator {
    public static func countWatchedBySeason(_ rows: [EpisodeWatched]) -> [Int: Int] {
        rows.reduce(into: [:]) { counts, row in counts[row.seasonNumber, default: 0] += 1 }
    }

    /// Segments for every real season; the current one is the first not fully watched, else the last.
    public static func compute(seasons: [TmdbSeasonSummary], watchedBySeason: [Int: Int]) -> SeasonProgress? {
        let segments = seasons
            .filter { $0.seasonNumber > 0 && $0.episodeCount > 0 }
            .sorted { $0.seasonNumber < $1.seasonNumber }
            .map { season in
                let watched = min(watchedBySeason[season.seasonNumber] ?? 0, season.episodeCount)
                return SeasonSegment(seasonNumber: season.seasonNumber, watched: watched, total: season.episodeCount)
            }
        guard let current = segments.first(where: { $0.watched < $0.total }) ?? segments.last else { return nil }
        return SeasonProgress(
            segments: segments,
            currentSeasonNumber: current.seasonNumber
        )
    }
}
