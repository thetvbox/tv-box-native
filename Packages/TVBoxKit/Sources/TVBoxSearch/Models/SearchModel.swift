import Foundation
import Observation
import os
import TVBoxData

/// Search: trending shows until the member types or filters, TMDB's matches once they pause, and filters by service and genre.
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
    /// Popular shows on each of the top few services, in the services' order.
    public private(set) var serviceShelves: [ServiceShelf] = []
    public private(set) var browsed: [TmdbShowSummary] = []
    public private(set) var browsePhase: LoadPhase = .idle
    public private(set) var platformNames: [Int: Set<String>] = [:]
    /// The service each show on screen streams on, for the badge on its poster.
    public private(set) var badges: [Int: ResolvedProvider] = [:]
    /// Shows already asked about, answered or not, so a lookup that failed doesn't leave a service filter waiting forever.
    private var lookedUp: Set<Int> = []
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

    /// Loads the popular shows on each of the top few services once the services are known; a service that fails is left out.
    public func loadServiceShelves() async {
        let picked = Array(topServices.prefix(SearchConstants.serviceShelfLimit))
        guard serviceShelves.isEmpty, !picked.isEmpty else { return }
        let tmdb = services.tmdb
        let region = services.region
        let found = await withTaskGroup(of: (Int, [TmdbShowSummary]?).self) { group in
            for (index, service) in picked.enumerated() {
                group.addTask {
                    (index, try? await tmdb.discoverShows(providerIDs: [service.providerID], genreIDs: [], region: region))
                }
            }
            var answers: [Int: [TmdbShowSummary]] = [:]
            for await (index, shows) in group {
                if let shows { answers[index] = shows }
            }
            return answers
        }
        guard !Task.isCancelled else { return }
        serviceShelves = picked.enumerated().compactMap { index, service in
            guard let shows = found[index], !shows.isEmpty else { return nil }
            return ServiceShelf(name: service.providerName, shows: shows)
        }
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
