import TVBoxData

/// A TVmaze stand-in that answers with fixed corrections.
public final class FakeTvmazeService: TvmazeService, Sendable {
    private let corrections: [EpisodeKey: String]

    public init(corrections: [EpisodeKey: String] = [:]) {
        self.corrections = corrections
    }

    public func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String] {
        corrections
    }
}
