import Foundation
import Observation
import os
import TVBoxData

/// Search: services' own charts and the week's trending shows until the member types, then TMDB's matches, and filters.
@MainActor
@Observable
public final class SearchModel {
    public typealias Sleeper = @Sendable (Duration) async throws -> Void

    public private(set) var trending: [TmdbShowSummary] = []
    public private(set) var trendingPhase: LoadPhase = .idle
    public private(set) var results: [TmdbShowSummary] = []
    public private(set) var resultsPhase: LoadPhase = .idle
    public private(set) var searchedQuery = ""
    public private(set) var errorMessage: String?
    public private(set) var genres: [TmdbGenre] = []
    public private(set) var popularPlatforms: [String] = []
    /// The region's top streaming services, with their logos, for browsing by service.
    public private(set) var topServices: [TmdbProviderListItem] = []
    /// Each service's own top shows, arrivals, and departures, in the services' order; empty when the guide has none to give.
    public private(set) var charts: [ServiceChart] = []
    public private(set) var chartsPhase: LoadPhase = .idle
    /// The charted shows read from TMDB so far, by id, for their posters.
    public private(set) var chartShows: [Int: TmdbShowSummary] = [:]
    /// The service whose chart the member picked this session, by id.
    private var pickedService: String?
    public private(set) var browsed: [TmdbShowSummary] = []
    public private(set) var browsePhase: LoadPhase = .idle
    public private(set) var platformNames: [Int: Set<String>] = [:]
    /// The service each show on screen streams on, for the badge on its poster.
    public private(set) var badges: [Int: ResolvedProvider] = [:]
    /// Shows already asked about, answered or not, so a lookup that failed doesn't leave a service filter waiting forever.
    private var lookedUp: Set<Int> = []
    /// Charted shows already read from TMDB, found or not, so one TMDB lacks isn't asked for again and its shelf stops waiting.
    private var chartLookups: Set<Int> = []
    public let recents: RecentSearches

    @ObservationIgnored private let services: SearchServices
    @ObservationIgnored private let logger = Logger(subsystem: SearchConstants.logSubsystem, category: SearchConstants.logCategory)
    @ObservationIgnored private let pause: Duration
    @ObservationIgnored private let sleep: Sleeper
    @ObservationIgnored private var providers: [TmdbProviderListItem] = []
    @ObservationIgnored private var searches = 0
    @ObservationIgnored private var inFlight: Task<[TmdbShowSummary], any Error>?
    @ObservationIgnored private var latestBrowse: [String] = []

    public init(
        services: SearchServices,
        recents: RecentSearches,
        pause: Duration = SearchConstants.typingPause,
        sleep: @escaping Sleeper = { try await Task.sleep(for: $0) }
    ) {
        self.services = services
        self.recents = recents
        self.pause = pause
        self.sleep = sleep
    }

    /// True while there is a query, so results show instead of trending.
    public var isSearching: Bool {
        !searchedQuery.isEmpty
    }

    /// The shows the filters work on: the matches while searching, else trending and what the filters browse.
    public var pool: [TmdbShowSummary] {
        guard !isSearching else { return results }
        var seen = Set<Int>()
        return (trending + browsed).filter { seen.insert($0.id).inserted }
    }

    /// The shows on screen once the filters are applied.
    public func shows(filteredBy filters: [SearchFacet]) -> [TmdbShowSummary] {
        SearchFacets.filter(pool, by: filters, platformNames: platformNames)
    }

    /// Every service and genre among the shows on screen, each with what picking it would leave.
    public func options(for filters: [SearchFacet]) -> FacetOptions {
        SearchFacets.options(for: pool, filters: filters, genres: genres, platformNames: platformNames)
    }

    /// True while a service filter waits to learn where some of the shows stream.
    public func isResolvingPlatforms(for filters: [SearchFacet]) -> Bool {
        filters.contains { if case .platform = $0 { true } else { false } }
            && pool.contains { platformNames[$0.id] == nil && !lookedUp.contains($0.id) }
    }

    /// Loads this week's trending shows once.
    public func loadTrending() async {
        guard trendingPhase.needsLoad else { return }
        trendingPhase = .loading
        do {
            trending = try await services.tmdb.trendingShows()
            trendingPhase = .loaded
        } catch where DataError.isCancellation(error) {
            trendingPhase = .idle
        } catch {
            errorMessage = DataError.message(for: error)
            trendingPhase = .failed
        }
    }

    /// Loads TMDB's genres and the region's top streaming services for filters and suggestions; whatever fails is tried again next time.
    public func loadFacets() async {
        guard genres.isEmpty || providers.isEmpty else { return }
        async let genreList = services.tmdb.tvGenres()
        async let providerList = services.tmdb.allTvProviders(region: services.region)
        do {
            genres = try await genreList.sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        } catch {
            logger.error("Genres failed to load: \(error.localizedDescription, privacy: .public)")
        }
        do {
            providers = try await providerList
            topServices = Array(providers.prefix(SearchConstants.popularPlatformLimit))
            popularPlatforms = topServices.map(\.providerName)
        } catch {
            logger.error("Streaming services failed to load: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Loads each service's charts once; when the guide fails, Search simply goes without them.
    public func loadCharts() async {
        guard chartsPhase.needsLoad else { return }
        chartsPhase = .loading
        do {
            charts = try await services.guide.charts(region: services.region)
            chartsPhase = .loaded
        } catch where DataError.isCancellation(error) {
            chartsPhase = .idle
        } catch {
            logger.error("Charts failed to load: \(error.localizedDescription, privacy: .public)")
            chartsPhase = .failed
        }
    }

    /// Reads the posters of one service's chart from TMDB, its Top 10 first so they land before the rest;
    /// a show TMDB can't find is left off.
    public func loadChartShows(for service: String) async {
        guard let chart = charts.first(where: { $0.service == service }) else { return }
        await lookUpChartShows(chart.top.map(\.tmdbID))
        await lookUpChartShows(chart.showIDs)
    }

    /// Reads every service's Top 10 in the background, one service at a time, so picking another service shows its chart at once.
    public func prefetchChartTops() async {
        for chart in charts {
            guard !Task.isCancelled else { return }
            await lookUpChartShows(chart.top.map(\.tmdbID))
        }
    }

    /// True while some of a chart list's shows are still being read, so its shelf holds their places.
    public func isLoading(_ list: [ChartShow]) -> Bool {
        list.contains { chartShows[$0.tmdbID] == nil && !chartLookups.contains($0.tmdbID) }
    }

    /// Reads charted shows not read yet; what arrives before a cancel is kept, and what it cut short is asked for again next time.
    private func lookUpChartShows(_ ids: [Int]) async {
        let missing = ids.filter { chartShows[$0] == nil && !chartLookups.contains($0) }
        guard !missing.isEmpty else { return }
        let tmdb = services.tmdb
        let found = await boundedResults(for: missing) { id in
            try? await TmdbShowSummary(tmdb.showDetail(id: id))
        }
        chartShows.merge(found) { _, new in new }
        guard !Task.isCancelled else { return }
        chartLookups.formUnion(missing)
    }

    /// The chart the member picked, or the first one when they haven't picked or that service has none here.
    public var pickedChart: ServiceChart? {
        charts.first { $0.service == pickedService } ?? charts.first
    }

    /// Shows another service's chart.
    public func pickChart(_ service: String) {
        pickedService = service
    }

    /// A chart's list as shows to put on screen, in its order, leaving out any not read yet.
    public func shows(in list: [ChartShow]) -> [TmdbShowSummary] {
        list.compactMap { chartShows[$0.tmdbID] }
    }

    /// Learns where each show on screen streams, for the service filters and the badges on the posters.
    public func resolvePlatforms() async {
        let missing = pool.map(\.id).filter { platformNames[$0] == nil }
        guard !missing.isEmpty else { return }
        let found = await services.streaming.lookup(missing, region: services.region)
        guard !Task.isCancelled else { return }
        platformNames.merge(found.names) { _, new in new }
        badges.merge(found.badges) { _, new in new }
        lookedUp.formUnion(missing)
    }

    /// Browses TMDB's popular shows for the filters when nothing is typed, reaching the whole catalog; only the newest answer lands.
    public func browse(_ filters: [SearchFacet]) async {
        let key = filters.map(\.id)
        latestBrowse = key
        guard !filters.isEmpty else {
            browsed = []
            browsePhase = .idle
            return
        }
        let request = BrowseRequest(filters, providers: providers)
        guard !request.unknownPlatform else {
            browsed = []
            browsePhase = .loaded
            return
        }
        browsePhase = .loading
        let tmdb = services.tmdb
        let region = services.region
        let answer = await Task {
            try await tmdb.discoverShows(providerIDs: request.providerIDs, genreIDs: request.genreIDs, region: region)
        }.result
        guard key == latestBrowse else { return }
        switch answer {
        case .success(let found):
            browsed = found
            browsePhase = .loaded
        case .failure:
            browsed = []
            browsePhase = .failed
        }
    }

    /// Searches once typing pauses; only the newest search's answer lands, even if the view's task is cancelled while TMDB answers.
    public func search(_ text: String) async {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        searches += 1
        let search = searches
        inFlight?.cancel()
        guard !query.isEmpty else {
            searchedQuery = ""
            results = []
            resultsPhase = .idle
            return
        }
        do { try await sleep(pause) } catch { return }
        guard search == searches else { return }
        searchedQuery = query
        resultsPhase = .loading
        errorMessage = nil
        let tmdb = services.tmdb
        let request = Task { try await tmdb.searchShows(query: query) }
        inFlight = request
        let answer = await request.result
        guard search == searches else { return }
        switch answer {
        case .success(let found):
            results = found
            resultsPhase = .loaded
        case .failure(let error) where DataError.isCancellation(error):
            resultsPhase = .idle
        case .failure(let error):
            errorMessage = DataError.message(for: error)
            resultsPhase = .failed
        }
    }
}

/// The TMDB ids for the picked services and genres; a service TMDB doesn't list means nothing can match.
private nonisolated struct BrowseRequest {
    let providerIDs: [Int]
    let genreIDs: [Int]
    let unknownPlatform: Bool

    init(_ filters: [SearchFacet], providers: [TmdbProviderListItem]) {
        var names: [String] = []
        var genres: [Int] = []
        for filter in filters {
            switch filter {
            case .platform(let name): names.append(name)
            case .genre(let genre): genres.append(genre.id)
            }
        }
        let ids = names.compactMap { name in providers.first { $0.providerName == name }?.providerID }
        providerIDs = ids
        genreIDs = genres
        unknownPlatform = !names.isEmpty && ids.isEmpty
    }
}
