import Foundation

/// What a search in plain words, or a page of filters, asks TMDB's discover for; every part is optional and they all have to hold.
public nonisolated struct ShowQuery: Equatable, Hashable, Sendable {
    /// Genres the show must all have.
    public var genreIDs: [Int] = []
    /// Genres the show may have any one of.
    public var anyGenreIDs: [Int] = []
    public var excludedGenreIDs: [Int] = []
    /// TMDB's keywords, a group for each theme asked for: any of a lone group, or the closest keyword of each when there are several.
    public var keywordGroups: [[Int]] = []
    public var excludedKeywordIDs: [Int] = []
    /// Streaming services the show must be on one of, in `region`.
    public var providerIDs: [Int] = []
    public var region: String?
    /// Where the show was made, as an ISO country code such as "GB".
    public var originCountry: String?
    /// The language it was made in, as an ISO code such as "ko".
    public var originalLanguage: String?
    public var firstYear: Int?
    public var lastYear: Int?
    /// The longest an episode may run, in minutes.
    public var longestEpisode: Int?
    /// Only shows that have finished their run.
    public var endedOnly = false
    /// Only shows made to tell one story in one season.
    public var miniseriesOnly = false
    /// TMDB's score out of 10 the show must reach.
    public var minimumScore: Double?
    /// The fewest people who must have rated the show, so one nobody has judged stays out.
    public var fewestVotes = ShowQuery.usualVotes

    public static let usualVotes = 30
    /// Enough for a show too new to have gathered many.
    public static let votesWhenNew = 3

    public init() {}

    /// Every show on any of some services and in any of some genres, however few have rated it.
    public static func browse(providerIDs: [Int], genreIDs: [Int], region: String) -> ShowQuery {
        var query = ShowQuery()
        query.providerIDs = providerIDs
        query.anyGenreIDs = genreIDs
        query.region = region
        query.fewestVotes = 0
        return query
    }

    /// Whether this is a page of filters rather than a search in words.
    public var isBrowse: Bool { fewestVotes == 0 }

    /// TMDB's discover parameters for the query, most popular first.
    var parameters: [String: String] {
        var params = [TmdbAPI.Param.sortBy: TmdbAPI.byPopularity, TmdbAPI.Param.includeAdult: TmdbAPI.notAdult]
        if fewestVotes > 0 { params[TmdbAPI.Param.voteCountAtLeast] = String(fewestVotes) }
        params[TmdbAPI.Param.withGenres] = genreIDs.isEmpty ? TmdbAPI.anyOf(anyGenreIDs) : TmdbAPI.allOf(genreIDs)
        params[TmdbAPI.Param.withoutGenres] = TmdbAPI.allOf(excludedGenreIDs)
        params[TmdbAPI.Param.withKeywords] = keywordGroups.count == 1
            ? TmdbAPI.anyOf(keywordGroups[0]) : TmdbAPI.allOf(keywordGroups.compactMap(\.first))
        params[TmdbAPI.Param.withoutKeywords] = TmdbAPI.allOf(excludedKeywordIDs)
        if !providerIDs.isEmpty {
            params[TmdbAPI.Param.withWatchProviders] = TmdbAPI.anyOf(providerIDs)
            params[TmdbAPI.Param.watchRegion] = region ?? TmdbAPI.defaultRegion
            params[TmdbAPI.Param.withMonetizationTypes] = TmdbAPI.freeToWatch
        }
        params[TmdbAPI.Param.withOriginCountry] = originCountry
        params[TmdbAPI.Param.withOriginalLanguage] = originalLanguage
        params[TmdbAPI.Param.firstAiredFrom] = firstYear.map { "\($0)\(TmdbAPI.yearStart)" }
        params[TmdbAPI.Param.firstAiredTo] = lastYear.map { "\($0)\(TmdbAPI.yearEnd)" }
        params[TmdbAPI.Param.runtimeAtMost] = longestEpisode.map(String.init)
        params[TmdbAPI.Param.withStatus] = endedOnly ? TmdbAPI.endedStatuses : nil
        params[TmdbAPI.Param.withType] = miniseriesOnly ? TmdbAPI.miniseriesType : nil
        params[TmdbAPI.Param.voteAverageAtLeast] = minimumScore.map { String($0) }
        return params.filter { !$0.value.isEmpty }
    }
}
