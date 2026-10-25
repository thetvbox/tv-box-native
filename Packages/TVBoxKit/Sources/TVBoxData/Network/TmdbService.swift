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
}

public extension TmdbService {
    /// Details for many shows at once; a show that fails to load is left out.
    func showDetails(ids: [Int]) async -> [Int: TmdbShowDetail] {
        await withTaskGroup(of: (Int, TmdbShowDetail?).self) { group in
            for id in Set(ids) {
                group.addTask { (id, try? await showDetail(id: id)) }
            }
            var details: [Int: TmdbShowDetail] = [:]
            for await (id, detail) in group {
                if let detail { details[id] = detail }
            }
            return details
        }
    }
}
