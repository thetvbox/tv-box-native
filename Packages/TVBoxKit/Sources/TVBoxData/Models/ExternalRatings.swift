import Foundation

/// IMDb and Rotten Tomatoes scores for a show, from OMDb.
public nonisolated struct ExternalRatings: Equatable, Sendable {
    public let imdbRating: Double?
    public let rottenTomatoesScore: Int?

    public init(imdbRating: Double?, rottenTomatoesScore: Int?) {
        self.imdbRating = imdbRating
        self.rottenTomatoesScore = rottenTomatoesScore
    }
}
