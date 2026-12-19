import Foundation
import Synchronization
@testable import TVBoxIntents

final class FakeWatchNextService: WatchNextService {
    private let state = Mutex(State())

    struct State {
        var waiting: [WaitingEpisode] = []
        var tracked: [ShowEntity] = []
        var marked: [String] = []
        var opened: [Int] = []
        var catalog: [ShowEntity] = []
        var watchlist: [Int] = []
        var watchTime = WatchTimeSummary(episodes: 0, minutes: 0, year: nil)
        var periods: [WatchTimePeriod] = []
        var failure: WatchNextError?
    }

    func configure(_ change: (inout State) -> Void) {
        state.withLock { change(&$0) }
    }

    var current: State {
        state.withLock { $0 }
    }

    func upNext() async throws -> [WaitingEpisode] {
        try state.withLock { state in
            if let failure = state.failure { throw failure }
            return state.waiting
        }
    }

    func trackedShows() async throws -> [ShowEntity] {
        state.withLock { $0.tracked }
    }

    func markNextWatched(_ show: ShowEntity) async throws -> MarkedEpisode {
        try record("next \(show.id)")
        return MarkedEpisode(showName: show.name, season: 1, number: 2, next: nil)
    }

    func markWatched(_ show: ShowEntity, season: Int, number: Int) async throws -> MarkedEpisode {
        try record("\(show.id) S\(season) E\(number)")
        return MarkedEpisode(showName: show.name, season: season, number: number, next: IntentFixtures.severance)
    }

    func open(_ show: ShowEntity) async {
        state.withLock { $0.opened.append(show.id) }
    }

    func show(id: Int) async throws -> ShowEntity? {
        state.withLock { state in state.catalog.first { $0.id == id } }
    }

    func addToWatchlist(_ show: ShowEntity) async throws -> Bool {
        try state.withLock { state in
            if let failure = state.failure { throw failure }
            guard !state.watchlist.contains(show.id) else { return false }
            state.watchlist.append(show.id)
            return true
        }
    }

    func watchTime(_ period: WatchTimePeriod) async throws -> WatchTimeSummary {
        state.withLock { state in
            state.periods.append(period)
            return state.watchTime
        }
    }

    private func record(_ entry: String) throws {
        try state.withLock { state in
            if let failure = state.failure { throw failure }
            state.marked.append(entry)
        }
    }
}

enum IntentFixtures {
    static let severance = WaitingEpisode(
        showID: 1, showName: "Severance", posterPath: "/sev.jpg", season: 2, number: 5,
        title: "Trojan's Horse", isNew: true, watched: 14, total: 19
    )
    static let bear = WaitingEpisode(
        showID: 2, showName: "The Bear", posterPath: nil, season: 3, number: 2, title: nil, isNew: false, watched: 20, total: 0
    )
}
