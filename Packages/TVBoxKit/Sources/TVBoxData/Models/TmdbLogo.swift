import Foundation

/// A show's name as its own title art draws it, on a clear background.
public nonisolated struct TmdbLogo: Decodable, Equatable, Hashable, Sendable {
    public let filePath: String
    /// Width over height, so its place is known before it loads.
    public let aspectRatio: Double
    let language: String?
    let voteAverage: Double

    enum CodingKeys: String, CodingKey {
        case filePath = "file_path"
        case aspectRatio = "aspect_ratio"
        case language = "iso_639_1"
        case voteAverage = "vote_average"
    }

    public init(filePath: String, aspectRatio: Double, language: String? = nil, voteAverage: Double = 0) {
        self.filePath = filePath
        self.aspectRatio = aspectRatio
        self.language = language
        self.voteAverage = voteAverage
    }
}

/// The artwork TMDB keeps for a show; only its logos are read.
nonisolated struct TmdbShowImages: Decodable, Sendable {
    let logos: [TmdbLogo]

    /// The best-liked logo in the app's language, else one with no language, leaving out drawings iOS can't decode.
    var best: TmdbLogo? {
        let usable = logos.filter { $0.filePath.hasSuffix(TmdbAPI.logoSuffix) && $0.aspectRatio > 0 }
        let own = usable.filter { $0.language == TmdbAPI.logoLanguage }
        return (own.isEmpty ? usable.filter { $0.language == nil } : own).max { $0.voteAverage < $1.voteAverage }
    }
}
