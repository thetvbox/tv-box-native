import Foundation
import TVBoxData

/// TMDB's answers for UI tests, read from the bundled OfflineCatalog.json so the app never touches the network.
nonisolated struct OfflineCatalog: TmdbService {
    private let fixture: Fixture

    init(bundle: Bundle = .main, now: Date = .now) {
        let url = bundle.url(forResource: OfflineConstants.catalogName, withExtension: OfflineConstants.catalogExtension)
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        let resolved = Self.resolvingRecentDates(in: text, now: now)
        fixture = (try? JSONDecoder().decode(Fixture.self, from: Data(resolved.utf8))) ?? Fixture()
    }

    /// Turns each `@daysAgo:N` placeholder into the day N days before today, so the catalog can hold episodes that just aired.
    private static func resolvingRecentDates(in text: String, now: Date) -> String {
        text.replacing(/@daysAgo:(\d+)/) { match in
            let day = Calendar.current.date(byAdding: .day, value: -(Int(match.1) ?? 0), to: now) ?? now
            return day.formatted(.iso8601.year().month().day())
        }
    }

    func searchShows(query: String) async throws -> [TmdbShowSummary] {
        fixture.trending.filter { $0.name.localizedStandardContains(query) }
    }

    func trendingShows() async throws -> [TmdbShowSummary] {
        fixture.trending
    }

    func tvGenres() async throws -> [TmdbGenre] {
        fixture.genres
    }

    func showDetail(id: Int) async throws -> TmdbShowDetail {
        guard let show = fixture.shows[String(id)] else { throw DataError.notFound }
        return show
    }

    func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail {
        guard let season = fixture.seasons[String(showID)]?[String(seasonNumber)] else { throw DataError.notFound }
        return season
    }

    func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        guard let providers = fixture.providers[String(showID)] else { throw DataError.notFound }
        return providers
    }

    func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        fixture.providerList
    }

    func discoverShows(providerIDs: [Int], genreIDs: [Int], region: String) async throws -> [TmdbShowSummary] {
        fixture.trending
    }
}

private nonisolated struct Fixture: Decodable, Sendable {
    var trending: [TmdbShowSummary] = []
    var genres: [TmdbGenre] = []
    var shows: [String: TmdbShowDetail] = [:]
    var seasons: [String: [String: TmdbSeasonDetail]] = [:]
    var providers: [String: TmdbWatchProviders] = [:]
    var providerList: [TmdbProviderListItem] = []
}

/// No corrected air dates, IMDb scores from a fixed table, and no season splits, for UI tests.
nonisolated struct OfflineScores: TvmazeService, OmdbService, SeasonSplitBackend {
    func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String] {
        [:]
    }

    func seasonSizes(imdbID: String?) async -> [Int]? {
        nil
    }

    func externalRatings(imdbID: String?) async -> ExternalRatings? {
        ExternalRatings(imdbRating: OfflineConstants.imdbRating, rottenTomatoesScore: OfflineConstants.rottenTomatoesScore)
    }

    func fetch(showID: Int) async throws -> [SeasonSplit] {
        []
    }

    func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]] {
        [:]
    }

    func record(showID: Int, splits: [SeasonSplit]) async throws {}
}
