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
        public var failure: DataError?
    }

    private let state = Mutex(Answers())
    private let providerCalls = Mutex<[Int]>([])

    public init() {}

    public func configure(_ change: (inout Answers) -> Void) {
        state.withLock { change(&$0) }
    }

    public var watchProviderCalls: [Int] {
        providerCalls.withLock { $0 }
    }

    private func answer<Value: Sendable>(_ read: (Answers) -> Value?) throws -> Value {
        let answers = state.withLock { $0 }
        if let failure = answers.failure { throw failure }
        guard let value = read(answers) else { throw DataError.notFound }
        return value
    }

    public func searchShows(query: String) async throws -> [TmdbShowSummary] {
        try answer { $0.shows }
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
        try answer { $0.seasons[showID]?[seasonNumber] }
    }

    public func watchProviders(showID: Int) async throws -> TmdbWatchProviders {
        providerCalls.withLock { $0.append(showID) }
        return try answer { $0.providers[showID] }
    }

    public func allTvProviders(region: String) async throws -> [TmdbProviderListItem] {
        try answer { $0.providerList }
    }
}
