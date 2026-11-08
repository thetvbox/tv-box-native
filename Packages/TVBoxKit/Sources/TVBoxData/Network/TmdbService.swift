import Foundation

/// Reads TV data from TMDB.
public nonisolated protocol TmdbService: Sendable {
    func searchShows(query: String) async throws -> [TmdbShowSummary]
    func trendingShows() async throws -> [TmdbShowSummary]
    func tvGenres() async throws -> [TmdbGenre]
    func showDetail(id: Int) async throws -> TmdbShowDetail
    func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail
    func watchProviders(showID: Int) async throws -> TmdbWatchProviders
    func allTvProviders(region: String) async throws -> [TmdbProviderListItem]
    func discoverShows(providerIDs: [Int], genreIDs: [Int], region: String) async throws -> [TmdbShowSummary]
}
