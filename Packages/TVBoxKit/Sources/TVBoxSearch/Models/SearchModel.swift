import Foundation
import Observation
import TVBoxData

/// Search: trending shows until the member types, then TMDB's matches once they pause.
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

    @ObservationIgnored private let tmdb: any TmdbService
    @ObservationIgnored private let pause: Duration
    @ObservationIgnored private let sleep: Sleeper

    public init(
        tmdb: any TmdbService,
        pause: Duration = SearchConstants.typingPause,
        sleep: @escaping Sleeper = { try await Task.sleep(for: $0) }
    ) {
        self.tmdb = tmdb
        self.pause = pause
        self.sleep = sleep
    }

    /// True while there is a query, so results show instead of trending.
    public var isSearching: Bool {
        !searchedQuery.isEmpty
    }

    /// Loads this week's trending shows once.
    public func loadTrending() async {
        guard trendingPhase.needsLoad else { return }
        trendingPhase = .loading
        do {
            trending = try await tmdb.trendingShows()
            trendingPhase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            trendingPhase = .failed
        }
    }

    /// Searches once typing pauses; a newer query cancels the calling task, so an older answer never lands.
    public func search(_ text: String) async {
        let query = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !query.isEmpty else {
            searchedQuery = ""
            results = []
            resultsPhase = .idle
            return
        }
        do { try await sleep(pause) } catch { return }
        searchedQuery = query
        resultsPhase = .loading
        errorMessage = nil
        do {
            let found = try await tmdb.searchShows(query: query)
            guard !Task.isCancelled else { return }
            results = found
            resultsPhase = .loaded
        } catch {
            guard !Task.isCancelled else { return }
            errorMessage = DataError.message(for: error)
            resultsPhase = .failed
        }
    }
}
