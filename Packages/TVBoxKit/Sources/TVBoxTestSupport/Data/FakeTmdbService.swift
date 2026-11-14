import Foundation
import Synchronization
import TVBoxData

/// Configurable TMDB stand-in; anything not configured is "not found".
public final class FakeTmdbService: TmdbService, Sendable {
    public struct Answers: Sendable {
        public var shows: [TmdbShowSummary] = []
        public var genres: [TmdbGenre] = []
        public var details: [Int: TmdbShowDetail] = [:]
        public var seasons: [Int: [Int: TmdbSeasonDetail]] = [:]
        public var providers: [Int: TmdbWatchProviders] = [:]
        public var providerList: [TmdbProviderListItem] = []
        public var discovered: [TmdbShowSummary] = []
        public var failure: DataError?
        /// Holds the next search until it opens; later searches answer at once.
        public var searchGate: AsyncGate?
        /// Holds the next discover request until it opens; later ones answer at once.
        public var discoverGate: AsyncGate?
    }

    private let state = Mutex(Answers())
    private let providerCalls = Mutex<[Int]>([])
    private let discoverRequests = Mutex<[DiscoverRequest]>([])
    private let seasonRequests = Mutex<[Int]>([])

    public init() {}

    public func configure(_ change: (inout Answers) -> Void) {
        state.withLock { change(&$0) }
    }

    public var watchProviderCalls: [Int] {
        providerCalls.withLock { $0 }
    }

    /// Every discover request, in order.
    public var discoverCalls: [DiscoverRequest] {
        discoverRequests.withLock { $0 }
    }

    /// The TMDB season numbers asked for, in order.
    public var seasonCalls: [Int] {
        seasonRequests.withLock { $0 }
    }

    private func answer<Value: Sendable>(_ read: (Answers) -> Value?) throws -> Value {
        let answers = state.withLock { $0 }
        if let failure = answers.failure { throw failure }
        guard let value = read(answers) else { throw DataError.notFound }
        return value
    }

    public func searchShows(query: String) async throws -> [TmdbShowSummary] {
        let gate = state.withLock { answers in
            defer { answers.searchGate = nil }
            return answers.searchGate
        }
        await gate?.wait()
        return try answer { $0.shows }
    }

    public func trendingShows() async throws -> [TmdbShowSummary] {
        try answer { $0.shows }
    }

    public func tvGenres() async throws -> [TmdbGenre] {
        try answer { $0.genres }
    }

    public func showDetail(id: Int) async throws -> TmdbShowDetail {
        try answer { $0.details[id] }
    }

    public func seasonDetail(showID: Int, seasonNumber: Int) async throws -> TmdbSeasonDetail {
        seasonRequests.withLock { $0.append(seasonNumber) }
        return try answer { $0.seasons[showID]?[seasonNumber] }
    }

    public func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        providerCalls.withLock { $0.append(showID) }
        return try answer { $0.providers[showID] }
    }

    /// Most popular in the region first, as TMDB's client hands them back.
    public func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        try answer { $0.providerList }.sorted { $0.priority(in: region) < $1.priority(in: region) }
    }

    public func discoverShows(providerIDs: [Int], genreIDs: [Int], region: String) async throws -> [TmdbShowSummary] {
        discoverRequests.withLock { $0.append(DiscoverRequest(providerIDs: providerIDs, genreIDs: genreIDs, region: region)) }
        let gate = state.withLock { answers in
            defer { answers.discoverGate = nil }
            return answers.discoverGate
        }
        await gate?.wait()
        return try answer { $0.discovered }
    }
}

/// The filters one discover request asked for.
public struct DiscoverRequest: Equatable, Sendable {
    public let providerIDs: [Int]
    public let genreIDs: [Int]
    public let region: String

    public init(providerIDs: [Int], genreIDs: [Int], region: String) {
        self.providerIDs = providerIDs
        self.genreIDs = genreIDs
        self.region = region
    }
}
