import TVBoxData

/// A TVmaze stand-in that answers with fixed corrections and season sizes.
public final class FakeTvmazeService: TvmazeService, Sendable {
    private let corrections: [EpisodeKey: String]
    private let sizes: [Int]?

    public init(corrections: [EpisodeKey: String] = [:], seasonSizes: [Int]? = nil) {
        self.corrections = corrections
        self.sizes = seasonSizes
    }

    public func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String] {
        corrections
    }

    public func seasonSizes(imdbID: String?) async -> [Int]? {
        sizes
    }
}
