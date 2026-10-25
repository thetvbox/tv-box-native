import Foundation

/// A season and episode number pair that identifies one episode of a show.
public nonisolated struct EpisodeKey: Hashable, Comparable, Sendable {
    public let season: Int
    public let episode: Int

    public init(season: Int, episode: Int) {
        self.season = season
        self.episode = episode
    }

    public static func < (lhs: EpisodeKey, rhs: EpisodeKey) -> Bool {
        (lhs.season, lhs.episode) < (rhs.season, rhs.episode)
    }
}
