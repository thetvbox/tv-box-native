import Foundation

/// A show's scores on IMDb and Rotten Tomatoes, and its page on the latter.
public nonisolated struct ExternalRatings: Equatable, Sendable {
    public let imdbRating: Double?
    /// The share of critics who liked it.
    public let rottenTomatoesScore: Int?
    /// The share of viewers who liked it, which many shows have when too few critics reviewed them.
    public let audienceScore: Int?
    public let rottenTomatoesPage: URL?

    public init(imdbRating: Double? = nil, rottenTomatoesScore: Int? = nil, audienceScore: Int? = nil, rottenTomatoesPage: URL? = nil) {
        self.imdbRating = imdbRating
        self.rottenTomatoesScore = rottenTomatoesScore
        self.audienceScore = audienceScore
        self.rottenTomatoesPage = rottenTomatoesPage
    }
}
