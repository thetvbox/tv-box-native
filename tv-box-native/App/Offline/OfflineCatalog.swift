import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// TMDB's answers for UI tests, read from the bundled OfflineCatalog.json so the app never touches the network.
nonisolated struct OfflineCatalog: TmdbService {
    private let fixture: Fixture
    private let faults: OfflineFaults

    init(bundle: Bundle = .main, now: Date = .now, faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        let url = bundle.url(forResource: OfflineConstants.catalogName, withExtension: OfflineConstants.catalogExtension)
        let text = url.flatMap { try? String(contentsOf: $0, encoding: .utf8) } ?? ""
        let resolved = Self.resolvingRecentDates(in: text, now: now)
        fixture = (try? JSONDecoder().decode(Fixture.self, from: SampleNames.catalog(Data(resolved.utf8)))) ?? Fixture()
    }

    /// Turns each `@daysAgo:N` placeholder into the day N days before today, so the catalog can hold episodes that just aired.
    private static func resolvingRecentDates(in text: String, now: Date) -> String {
        text.replacing(/@daysAgo:(\d+)/) { match in
            let day = Calendar.current.date(byAdding: .day, value: -(Int(match.1) ?? 0), to: now) ?? now
            return day.formatted(.iso8601.year().month().day())
        }
    }

    func searchShows(query: String) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked()
        return fixture.catalog.filter { $0.name.localizedStandardContains(query) }
    }

    func trendingShows() async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked()
        return fixture.trending
    }

    func tvGenres() async throws -> [TmdbGenre] {
        try await faults.failIfAsked()
        return fixture.genres
    }

    func showDetail(id: Int) async throws -> TmdbShowDetail {
        try await faults.failIfAsked(String(id))
        guard let show = fixture.shows[String(id)] else { throw DataError.notFound }
        return show
    }

    func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail {
        try await faults.failIfAsked(String(showID))
        guard let season = fixture.seasons[String(showID)]?[String(seasonNumber)] else { throw DataError.notFound }
        return season
    }

    func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        try await faults.failIfAsked(String(showID))
        guard let providers = fixture.providers[String(showID)] else { throw DataError.notFound }
        return providers
    }

    func findShow(tvdbID: Int) async throws -> TmdbShowSummary? {
        try await faults.failIfAsked()
        return fixture.shows.values.first { $0.externalIDs?.tvdbID == tvdbID }.map(TmdbShowSummary.init)
    }

    func recommendations(showID: Int) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked(String(showID))
        return fixture.catalog.filter { $0.id != showID }
    }

    func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        try await faults.failIfAsked()
        return faults.isGone() ? [] : fixture.providerList
    }

    /// The catalog's shows with every genre asked for, as TMDB's discover narrows them.
    func discoverShows(matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked()
        return fixture.catalog.filter { show in query.genreIDs.allSatisfy { (show.genreIDs ?? []).contains($0) } }
    }

    func discoverShows(providerIDs: [Int], genreIDs: [Int], region: String) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked()
        return fixture.trending
    }
}

private nonisolated struct Fixture: Decodable, Sendable {
    var trending: [TmdbShowSummary] = []
    var catalog: [TmdbShowSummary] = []
    var genres: [TmdbGenre] = []
    var shows: [String: TmdbShowDetail] = [:]
    var seasons: [String: [String: TmdbSeasonDetail]] = [:]
    var providers: [String: TmdbWatchProviders] = [:]
    var providerList: [TmdbProviderListItem] = []
}

/// No corrected air dates, fixed IMDb scores, and season splits kept in memory; opening Slow Horses records its split, for UI tests.
nonisolated final class OfflineScores: TvmazeService, OmdbService, SeasonSplitBackend {
    private let faults: OfflineFaults
    private let recorded = Mutex<[Int: [SeasonSplit]]>([:])

    init(faults: OfflineFaults) {
        self.faults = faults
    }

    func correctedAirDates(imdbID: String?) async -> [EpisodeKey: String] {
        [:]
    }

    func seasonSizes(imdbID: String?) async -> [Int]? {
        imdbID.flatMap { OfflineConstants.streamerSeasonSizes[$0] }
    }

    /// Like OMDb, which looks scores up by IMDb ID, a show without one has none.
    func externalRatings(imdbID: String?) async -> ExternalRatings? {
        guard imdbID != nil else { return nil }
        return ExternalRatings(imdbRating: OfflineConstants.imdbRating, rottenTomatoesScore: OfflineConstants.rottenTomatoesScore)
    }

    func fetch(showID: Int) async throws -> [SeasonSplit] {
        try await faults.failIfAsked()
        return recorded.withLock { $0[showID] ?? [] }
    }

    func fetch(showIDs: [Int]) async throws -> [Int: [SeasonSplit]] {
        try await faults.failIfAsked()
        return recorded.withLock { splits in splits.filter { showIDs.contains($0.key) } }
    }

    func record(showID: Int, splits: [SeasonSplit]) async throws {
        recorded.withLock { $0[showID, default: []] += splits }
    }
}
