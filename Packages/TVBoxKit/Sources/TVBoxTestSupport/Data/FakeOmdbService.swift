import TVBoxData

/// An OMDb stand-in that answers every lookup with fixed scores.
public final class FakeOmdbService: OmdbService, Sendable {
    private let ratings: ExternalRatings?

    public init(ratings: ExternalRatings? = nil) {
        self.ratings = ratings
    }

    public func externalRatings(imdbID: String?) async -> ExternalRatings? {
        ratings
    }
}
