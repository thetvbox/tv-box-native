import Foundation

/// What a search in plain words asks TMDB's discover for; every part is optional and they all have to hold.
public nonisolated struct ShowQuery: Equatable, Hashable, Sendable {
    /// Genres the show must all have.
    public var genreIDs: [Int]
    /// Where the show was made, as an ISO country code such as "GB".
    public var originCountry: String?
    /// The language it was made in, as an ISO code such as "ko".
    public var originalLanguage: String?
    public var firstYear: Int?
    public var lastYear: Int?
    /// The longest an episode may run, in minutes.
    public var longestEpisode: Int?
    /// Only shows that have finished their run.
    public var endedOnly: Bool
    /// TMDB's score out of 10 the show must reach.
    public var minimumScore: Double?

    public init(
        genreIDs: [Int] = [],
        originCountry: String? = nil,
        originalLanguage: String? = nil,
        firstYear: Int? = nil,
        lastYear: Int? = nil,
        longestEpisode: Int? = nil,
        endedOnly: Bool = false,
        minimumScore: Double? = nil
    ) {
        self.genreIDs = genreIDs
        self.originCountry = originCountry
        self.originalLanguage = originalLanguage
        self.firstYear = firstYear
        self.lastYear = lastYear
        self.longestEpisode = longestEpisode
        self.endedOnly = endedOnly
        self.minimumScore = minimumScore
    }

    /// TMDB's discover parameters for the query, most popular first and only shows enough people have rated.
    var parameters: [String: String] {
        var params = [TmdbAPI.Param.sortBy: TmdbAPI.byPopularity, TmdbAPI.Param.includeAdult: TmdbAPI.notAdult,
                      TmdbAPI.Param.voteCountAtLeast: String(TmdbAPI.fewestVotes)]
        if !genreIDs.isEmpty { params[TmdbAPI.Param.withGenres] = Set(genreIDs).sorted().map(String.init).joined(separator: ",") }
        params[TmdbAPI.Param.withOriginCountry] = originCountry
        params[TmdbAPI.Param.withOriginalLanguage] = originalLanguage
        params[TmdbAPI.Param.firstAiredFrom] = firstYear.map { "\($0)\(TmdbAPI.yearStart)" }
        params[TmdbAPI.Param.firstAiredTo] = lastYear.map { "\($0)\(TmdbAPI.yearEnd)" }
        params[TmdbAPI.Param.runtimeAtMost] = longestEpisode.map(String.init)
        params[TmdbAPI.Param.withStatus] = endedOnly ? TmdbAPI.endedStatuses : nil
        params[TmdbAPI.Param.voteAverageAtLeast] = minimumScore.map { String($0) }
        return params
    }
}
