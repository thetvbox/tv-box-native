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

        let cacheKey = ([TmdbAPI.cachePrefix, path] + sorted.map { "\($0.key)=\($0.value)" }).joined(separator: "|")
        return APIRequest(url: baseURL.appending(path: path).appending(queryItems: items), cacheKey: cacheKey, timeToLive: timeToLive)
    }
}

private nonisolated struct ResultsPage<Item: Decodable & Sendable>: Decodable, Sendable {
    let results: [Item]
}

private nonisolated struct GenreList: Decodable, Sendable {
    let genres: [TmdbGenre]
}
