import TVBoxData

public final class FakeTraktService: TraktService, Sendable {
    private let known: ExternalRatings?

    public init(scores: ExternalRatings? = nil) {
        known = scores
    }

    public func scores(imdbID: String?) async -> ExternalRatings? {
        known
    }
}
