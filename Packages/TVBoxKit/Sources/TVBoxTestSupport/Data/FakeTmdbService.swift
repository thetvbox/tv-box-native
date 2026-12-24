import Foundation
import Synchronization
import TVBoxData

public final class FakeTmdbService: TmdbService, Sendable {
    public struct Answers: Sendable {
        public var shows: [TmdbShowSummary] = []
        public var genres: [TmdbGenre] = []
        public var details: [Int: TmdbShowDetail] = [:]
        public var seasons: [Int: [Int: TmdbSeasonDetail]] = [:]
        public var logos: [Int: TmdbLogo] = [:]
        public var providers: [Int: TmdbWatchProviders] = [:]
        public var providerList: [TmdbProviderListItem] = []
        public var discovered: [TmdbShowSummary] = []
        public var found: [Int: TmdbShowSummary] = [:]
        public var recommended: [Int: [TmdbShowSummary]] = [:]
        /// TMDB's keywords; a search gets the ones holding its words.
        public var keywords: [TmdbKeyword] = []
        /// Everyone TMDB knows; a search gets those whose name holds its words.
        public var people: [TmdbPerson] = []
        public var credits: [Int: TmdbTVCredits] = [:]
        public var facts: [Int: TmdbShowFacts] = [:]
        /// What a title search finds instead of `shows`, when it answers.
        public var search: (@Sendable (String) -> [TmdbShowSummary]?)?
        /// What a query finds instead of `discovered`, when it answers.
        public var discover: (@Sendable (ShowQuery) -> [TmdbShowSummary]?)?
        public var failure: DataError?
        /// Any other error to throw, such as a cancellation, ahead of `failure`.
        public var thrown: (any Error & Sendable)?
        public var searchGate: AsyncGate?
        public var discoverGate: AsyncGate?
    }

    private let state = Mutex(Answers())
    private let providerCalls = Mutex<[Int]>([])
    private let discoverRequests = Mutex<[DiscoverRequest]>([])
    private let seasonRequests = Mutex<[Int]>([])
    private let peopleRequests = Mutex<[String]>([])
    private let queries = Mutex<[ShowQuery]>([])

    public init() {}

    public func configure(_ change: (inout Answers) -> Void) {
        state.withLock { change(&$0) }
    }

    public var watchProviderCalls: [Int] {
        providerCalls.withLock { $0 }
    }

    public var discoverCalls: [DiscoverRequest] {
        discoverRequests.withLock { $0 }
    }

    /// Every plain-words query asked, in order.
    public var queryCalls: [ShowQuery] {
        queries.withLock { $0 }
    }

    /// Every name looked for among people, in order.
    public var peopleCalls: [String] {
        peopleRequests.withLock { $0 }
    }

    public var seasonCalls: [Int] {
        seasonRequests.withLock { $0 }
    }

    private func answer<Value: Sendable>(_ read: (Answers) -> Value?) throws -> Value {
        let answers = state.withLock { $0 }
        if let thrown = answers.thrown { throw thrown }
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
        return try answer { $0.search?(query) ?? $0.shows }
    }

    public func people(named name: String) async throws -> [TmdbPerson] {
        peopleRequests.withLock { $0.append(name) }
        return try answer { answers in answers.people.filter { $0.name.localizedStandardContains(name) } }
    }

    public func tvCredits(personID: Int) async throws -> TmdbTVCredits {
        try answer { $0.credits[personID] }
    }

    public func titleLogo(showID: Int) async throws -> TmdbLogo? {
        let logos = try answer { $0.logos }
        return logos[showID]
    }

    public func showFacts(id: Int) async throws -> TmdbShowFacts {
        try answer { $0.facts[id] }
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

    public func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        try answer { $0.providerList }.sorted { $0.priority(in: region) < $1.priority(in: region) }
    }

    public func findShow(tvdbID: Int) async throws -> TmdbShowSummary? {
        try answer { answers in Optional(answers.found[tvdbID]) }
    }

    public func recommendations(showID: Int) async throws -> [TmdbShowSummary] {
        try answer { $0.recommended[showID] ?? [] }
    }

    public func discoverShows(matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        queries.withLock { $0.append(query) }
        return try answer { $0.discover?(query) ?? $0.discovered }
    }

    public func keywords(matching words: String) async throws -> [TmdbKeyword] {
        try answer { $0.keywords.filter { $0.name.contains(words) } }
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
