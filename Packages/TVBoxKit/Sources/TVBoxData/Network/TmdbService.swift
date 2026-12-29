import Foundation

/// Reads TV data from TMDB.
public nonisolated protocol TmdbService: Sendable {
    func searchShows(query: String) async throws -> [TmdbShowSummary]
    func trendingShows() async throws -> [TmdbShowSummary]
    func tvGenres() async throws -> [TmdbGenre]
    func showDetail(id: Int) async throws -> TmdbShowDetail
    func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail
    /// The show's name as its title art draws it, or nil when TMDB has none.
    func titleLogo(showID: Int) async throws -> TmdbLogo?
    func watchProviders(showID: Int) async throws -> TmdbWatchProviders
    /// Where one season streams, which can differ from the show: older seasons are often sold on elsewhere.
    func watchProviders(showID: Int, season: Int) async throws -> TmdbWatchProviders
    /// Every streaming service in the region, most popular there first.
    func allTvProviders(region: String) async throws -> [TmdbProviderListItem]
    /// Shows matching a search in words or a page of filters, most popular first.
    func discoverShows(matching query: ShowQuery) async throws -> [TmdbShowSummary]
    /// TMDB's keywords holding the words, such as "horror" and "folk horror" for "horror".
    func keywords(matching words: String) async throws -> [TmdbKeyword]
    /// The show TMDB lists under a TVDB id, or nil when it has none.
    func findShow(tvdbID: Int) async throws -> TmdbShowSummary?
    /// Shows TMDB suggests to people who watched this one, best first.
    func recommendations(showID: Int) async throws -> [TmdbShowSummary]
    /// People by that name, or part of it, best known first.
    func people(named name: String) async throws -> [TmdbPerson]
    /// Every show someone was in or worked on.
    func tvCredits(personID: Int) async throws -> TmdbTVCredits
    /// A show's themes, services, length, and makers, for checking it against a search.
    func showFacts(id: Int) async throws -> TmdbShowFacts
}
