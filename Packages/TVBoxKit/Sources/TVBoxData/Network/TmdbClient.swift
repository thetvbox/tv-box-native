import Foundation

/// TMDB over HTTP with an API key, an English language default, and cached answers.
public nonisolated final class TmdbClient: TmdbService {
    private let http: CachedHTTPClient
    private let apiKey: String
    private let baseURL: URL

    public convenience init(http: CachedHTTPClient, apiKey: String) {
        self.init(http: http, apiKey: apiKey, baseURL: TmdbAPI.baseURL)
    }

    public init(http: CachedHTTPClient, apiKey: String, baseURL: URL) {
        self.http = http
        self.apiKey = apiKey
        self.baseURL = baseURL
    }

    public func searchShows(query: String) async throws -> [TmdbShowSummary] {
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return [] }
        let params = [
            TmdbAPI.Param.query: query,
            TmdbAPI.Param.includeAdult: TmdbAPI.notAdult,
            TmdbAPI.Param.page: TmdbAPI.firstPage
        ]
        let page: ResultsPage<TmdbShowSummary> = try await fetch(TmdbAPI.Path.search, params: params, timeToLive: nil)
        return page.results
    }

    public func trendingShows() async throws -> [TmdbShowSummary] {
        let page: ResultsPage<TmdbShowSummary> = try await fetch(TmdbAPI.Path.trending, timeToLive: NetworkConstants.TimeToLive.trending)
        return page.results
    }

    public func tvGenres() async throws -> [TmdbGenre] {
        let list: GenreList = try await fetch(TmdbAPI.Path.genres, timeToLive: NetworkConstants.TimeToLive.genres)
        return list.genres
    }

    public func showDetail(id: Int) async throws -> TmdbShowDetail {
        try await fetch(
            TmdbAPI.Path.show(id),
            params: [TmdbAPI.Param.appendToResponse: TmdbAPI.externalIDs],
            timeToLive: NetworkConstants.TimeToLive.showDetail
        )
    }

    public func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail {
        try await fetch(TmdbAPI.Path.season(show: showID, number: seasonNumber), timeToLive: NetworkConstants.TimeToLive.season)
    }

    public func titleLogo(showID: Int) async throws -> TmdbLogo? {
        let images: TmdbShowImages = try await fetch(
            TmdbAPI.Path.images(showID),
            params: [TmdbAPI.Param.imageLanguages: TmdbAPI.logoLanguages],
            timeToLive: NetworkConstants.TimeToLive.logo
        )
        return images.best
    }

    public func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        try await fetch(TmdbAPI.Path.watchProviders(showID), timeToLive: NetworkConstants.TimeToLive.providers)
    }

    public func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        let page: ResultsPage<TmdbProviderListItem> = try await fetch(
            TmdbAPI.Path.providerList,
            params: [TmdbAPI.Param.watchRegion: region],
            timeToLive: NetworkConstants.TimeToLive.providerList
        )
        return page.results.sorted { $0.priority(in: region) < $1.priority(in: region) }
    }

    public func discoverShows(matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        try await discover(query.parameters)
    }

    /// The most popular shows streaming free on any of the providers in the region and in any of the genres.
    public func discoverShows(providerIDs: [Int], genreIDs: [Int], region: String) async throws -> [TmdbShowSummary] {
        var params = [TmdbAPI.Param.sortBy: TmdbAPI.byPopularity, TmdbAPI.Param.includeAdult: TmdbAPI.notAdult]
        if !providerIDs.isEmpty {
            params[TmdbAPI.Param.withWatchProviders] = TmdbAPI.anyOf(providerIDs)
            params[TmdbAPI.Param.watchRegion] = region
            params[TmdbAPI.Param.withMonetizationTypes] = TmdbAPI.freeToWatch
        }
        if !genreIDs.isEmpty { params[TmdbAPI.Param.withGenres] = TmdbAPI.anyOf(genreIDs) }
        return try await discover(params)
    }

    /// The first pages of a discover, read together and joined in order, one entry per show.
    private func discover(_ filters: [String: String]) async throws -> [TmdbShowSummary] {
        let shows = try await withThrowingTaskGroup(of: (Int, [TmdbShowSummary]).self) { group in
            for page in 1 ... DataLimits.discoverPageCount {
                var params = filters
                params[TmdbAPI.Param.page] = String(page)
                let pageParams = params
                group.addTask {
                    let results: ResultsPage<TmdbShowSummary> = try await self.fetch(
                        TmdbAPI.Path.discover, params: pageParams, timeToLive: NetworkConstants.TimeToLive.discover
                    )
                    return (page, results.results)
                }
            }
            var collected: [(Int, [TmdbShowSummary])] = []
            for try await page in group { collected.append(page) }
            return collected.sorted { $0.0 < $1.0 }.flatMap(\.1)
        }
        var seen = Set<Int>()
        return shows.filter { seen.insert($0.id).inserted }
    }

    public func keywords(matching words: String) async throws -> [TmdbKeyword] {
        let page: ResultsPage<TmdbKeyword> = try await fetch(
            TmdbAPI.Path.searchKeywords,
            params: [TmdbAPI.Param.query: words, TmdbAPI.Param.page: TmdbAPI.firstPage],
            timeToLive: NetworkConstants.TimeToLive.keywords
        )
        return page.results
    }

    public func findShow(tvdbID: Int) async throws -> TmdbShowSummary? {
        let found: TmdbFindResults = try await fetch(
            TmdbAPI.Path.find(tvdbID),
            params: [TmdbAPI.Param.externalSource: TmdbAPI.tvdbSource],
            timeToLive: NetworkConstants.TimeToLive.showDetail
        )
        return found.tvResults.first
    }

    public func recommendations(showID: Int) async throws -> [TmdbShowSummary] {
        let page: ResultsPage<TmdbShowSummary> = try await fetch(
            TmdbAPI.Path.recommendations(showID), timeToLive: NetworkConstants.TimeToLive.discover
        )
        return page.results
    }

    public func people(named name: String) async throws -> [TmdbPerson] {
        guard !name.isEmpty else { return [] }
        let page: ResultsPage<TmdbPerson> = try await fetch(
            TmdbAPI.Path.searchPeople,
            params: [TmdbAPI.Param.query: name, TmdbAPI.Param.includeAdult: TmdbAPI.notAdult, TmdbAPI.Param.page: TmdbAPI.firstPage],
            timeToLive: NetworkConstants.TimeToLive.people
        )
        return page.results
    }

    public func tvCredits(personID: Int) async throws -> TmdbTVCredits {
        try await fetch(TmdbAPI.Path.credits(personID), timeToLive: NetworkConstants.TimeToLive.people)
    }

    public func showFacts(id: Int) async throws -> TmdbShowFacts {
        try await fetch(
            TmdbAPI.Path.show(id),
            params: [TmdbAPI.Param.appendToResponse: TmdbAPI.factParts],
            timeToLive: NetworkConstants.TimeToLive.showFacts
        )
    }

    private func fetch<Value: Decodable & Sendable>(
        _ path: String,
        params: [String: String] = [:],
        timeToLive: TimeInterval?
    ) async throws -> Value {
        guard !apiKey.isEmpty else { throw DataError.notConfigured }
        return try await http.decoded(Value.self, for: request(path: path, params: params, timeToLive: timeToLive))
    }

    private func request(path: String, params: [String: String], timeToLive: TimeInterval?) -> APIRequest {
        let sorted = params.sorted { $0.key < $1.key }
        var items = [
            URLQueryItem(name: TmdbAPI.Param.apiKey, value: apiKey),
            URLQueryItem(name: TmdbAPI.Param.language, value: TmdbAPI.language)
        ]
        items += sorted.map { URLQueryItem(name: $0.key, value: $0.value) }

        let parts = [TmdbAPI.cachePrefix, path] + sorted.map { "\($0.key)=\($0.value)" }
        let cacheKey = parts.joined(separator: NetworkConstants.cacheKeySeparator)
        return APIRequest(url: baseURL.appending(path: path).appending(queryItems: items), cacheKey: cacheKey, timeToLive: timeToLive)
    }
}

private nonisolated struct ResultsPage<Item: Decodable & Sendable>: Decodable, Sendable {
    let results: [Item]
}

private nonisolated struct GenreList: Decodable, Sendable {
    let genres: [TmdbGenre]
}
