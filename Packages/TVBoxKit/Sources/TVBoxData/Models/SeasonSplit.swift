import Foundation

/// One TMDB season that the streamer numbers as several seasons, with each part's episode count.
public nonisolated struct SeasonSplit: Codable, Equatable, Sendable {
    public let tmdbSeason: Int
    public let partSizes: [Int]

    public init(tmdbSeason: Int, partSizes: [Int]) {
        self.tmdbSeason = tmdbSeason
        self.partSizes = partSizes
    }

    enum CodingKeys: String, CodingKey {
        case tmdbSeason = "tmdb_season"
        case partSizes = "part_sizes"
    }
}

/// Where a streamer season sits inside its TMDB season; a nil size means "the rest of the season".
public nonisolated struct SeasonPart: Equatable, Sendable {
    public let tmdbSeason: Int
    public let episodeOffset: Int
    public let size: Int?

    public init(tmdbSeason: Int, episodeOffset: Int, size: Int?) {
        self.tmdbSeason = tmdbSeason
        self.episodeOffset = episodeOffset
        self.size = size
    }

    /// True when the streamer season is the whole TMDB season.
    var isWholeSeason: Bool {
        episodeOffset == 0 && size == nil
    }

    /// True when a TMDB episode number falls inside this part.
    func contains(episode: Int) -> Bool {
        episode > episodeOffset && size.map { episode <= episodeOffset + $0 } ?? true
    }
}
