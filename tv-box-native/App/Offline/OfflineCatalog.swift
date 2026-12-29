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
        let catalog = OfflineHeavySeeds.catalog(SampleNames.catalog(Data(resolved.utf8)))
        fixture = (try? JSONDecoder().decode(Fixture.self, from: catalog)) ?? Fixture()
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
        return fixture.trending + fixture.fresh.filter { $0.id == OfflineConstants.Watching.harborLights }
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

    /// Only Shōgun has title art, so the other shows' names show in words.
    func titleLogo(showID: Int) async throws -> TmdbLogo? {
        guard showID == OfflineConstants.Watching.shogun else { return nil }
        return TmdbLogo(filePath: OfflineConstants.logoPath, aspectRatio: OfflineConstants.logoAspectRatio)
    }

    func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        try await faults.failIfAsked(String(showID))
        guard let providers = fixture.providers[String(showID)] else { throw DataError.notFound }
        return providers
    }

    func watchProviders(showID: Int, season: Int) async throws -> TmdbWatchProviders {
        try await watchProviders(showID: showID)
    }

    func findShow(tvdbID: Int) async throws -> TmdbShowSummary? {
        try await faults.failIfAsked()
        return fixture.shows.values.first { $0.externalIDs?.tvdbID == tvdbID }.map(TmdbShowSummary.init)
    }

    func recommendations(showID: Int) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked(String(showID))
        return (fixture.catalog + fixture.fresh).filter { $0.id != showID }
    }

    func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        try await faults.failIfAsked()
        return faults.isGone() ? [] : fixture.providerList
    }

    /// Trending for a page of filters, else the catalog and its newest shows, narrowed by genre, keyword, and year as TMDB does.
    func discoverShows(matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        try await faults.failIfAsked(fault(for: query))
        if query.isBrowse { return fixture.trending }
        if query.providerIDs == [OfflineConstants.quietServiceID] { return [] }
        return (fixture.catalog + fixture.fresh).filter { show in
            let genres = Set(show.genreIDs ?? [])
            let keywords = query.keywordGroups.allSatisfy { group in
                group.contains { fixture.keywordShows[String($0)]?.contains(show.id) == true }
            }
            let began = show.firstYear ?? 0
            return keywords && genres.isSuperset(of: query.genreIDs)
                && (query.anyGenreIDs.isEmpty || !genres.isDisjoint(with: query.anyGenreIDs))
                && began >= query.firstYear ?? .min && began <= query.lastYear ?? .max
        }
    }

    /// A search, a service's page, and the genre tiles, which ask on their own, each fail apart from the others.
    private func fault(for query: ShowQuery) -> String {
        guard query.isBrowse else { return "" }
        return query.anyGenreIDs.isEmpty ? OfflineConstants.browseFault : OfflineConstants.genreFault
    }

    func keywords(matching words: String) async throws -> [TmdbKeyword] {
        try await faults.failIfAsked()
        return fixture.keywords.filter { $0.name.localizedStandardContains(words) }
    }

    func people(named name: String) async throws -> [TmdbPerson] {
        try await faults.failIfAsked()
        return fixture.people.filter { $0.name.localizedStandardContains(name) }
    }

    func tvCredits(personID: Int) async throws -> TmdbTVCredits {
        try await faults.failIfAsked()
        guard let credits = fixture.credits[String(personID)] else { throw DataError.notFound }
        return credits
    }

    func showFacts(id: Int) async throws -> TmdbShowFacts {
        guard let facts = fixture.facts[String(id)] else { throw DataError.notFound }
        return facts
    }
}

private nonisolated struct Fixture: Decodable, Sendable {
    var trending: [TmdbShowSummary] = []
    var catalog: [TmdbShowSummary] = []
    /// Shows that began in the last year, which only discover and recommendations find.
    var fresh: [TmdbShowSummary] = []
    var keywords: [TmdbKeyword] = []
    var keywordShows: [String: [Int]] = [:]
    var people: [TmdbPerson] = []
    var credits: [String: TmdbTVCredits] = [:]
    var facts: [String: TmdbShowFacts] = [:]
    var genres: [TmdbGenre] = []
    var shows: [String: TmdbShowDetail] = [:]
    var seasons: [String: [String: TmdbSeasonDetail]] = [:]
    var providers: [String: TmdbWatchProviders] = [:]
    var providerList: [TmdbProviderListItem] = []
}

/// One show's corrected air date, fixed IMDb scores, and season splits kept in memory; opening Slow Horses records its split, for UI tests.
nonisolated final class OfflineScores: TvmazeService, TraktService, SeasonSplitBackend {
    private let faults: OfflineFaults
    private let recorded = Mutex<[Int: [SeasonSplit]]>([:])

    init(faults: OfflineFaults) {
        self.faults = faults
    }

    func schedule(imdbID: String?) async -> EpisodeSchedule {
        guard imdbID == OfflineConstants.Airing.secondFairwayIMDbID else { return EpisodeSchedule(days: [:]) }
        let tomorrow = Calendar.current.date(byAdding: .day, value: 1, to: .now) ?? .now
        let day = tomorrow.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        return EpisodeSchedule(days: [OfflineConstants.Airing.secondFairwayFinale: day])
    }

    func seasonSizes(imdbID: String?) async -> [Int]? {
        imdbID.flatMap { OfflineConstants.streamerSeasonSizes[$0] }
    }

    /// Like Trakt, which looks scores up by IMDb ID, a show without one has none; one show has a page but no Tomatometer.
    func scores(imdbID: String?) async -> ExternalRatings? {
        guard let imdbID else { return nil }
        if imdbID == OfflineConstants.unscoredIMDbID {
            return ExternalRatings(imdbRating: OfflineConstants.imdbRating, rottenTomatoesPage: OfflineConstants.rottenTomatoesPage)
        }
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
