import Foundation
import TVBoxData

public final class FakeWatchedBackend: WatchedBackend, @unchecked Sendable {
    public var episodes: [EpisodeWatched]
    public var summaries: [ShowWatchSummary] = []
    public var failure: (any Error)?
    public var deleteFailure: (any Error)?
    public var failingEpisodes: Set<EpisodeKey> = []
    public var yieldsBeforeSaving = false

    /// The shows asked about together, one entry per read.
    public private(set) var batches: [[Int]] = []
    public private(set) var upserted: [[EpisodeWatched]] = []
    public private(set) var deleted: [[EpisodeKey]] = []
    public private(set) var imported: [[EpisodeWatched]] = []

    public init(episodes: [EpisodeWatched] = []) {
        self.episodes = episodes
    }

    public func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched] {
        if let failure { throw failure }
        return episodes.filter { $0.userID == userID && $0.showID == showID }
    }

    public func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched] {
        batches.append(showIDs)
        if let failure { throw failure }
        let wanted = Set(showIDs)
        return episodes.filter { $0.userID == userID && wanted.contains($0.showID) }
    }

    public func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched] {
        if let failure { throw failure }
        return episodes.filter { $0.userID == userID && (!datedOnly || !$0.watchedAtUnknown) }
    }

    public func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>] {
        if let failure { throw failure }
        return episodes.filter { $0.showID == showID && $0.key == episode }.map { WithUser(row: $0, username: "ada") }
    }

    public func fetchShowSummaries(ofMembers memberIDs: [UUID]) async throws -> [ShowWatchSummary] {
        if let failure { throw failure }
        return summaries.filter { memberIDs.contains($0.userID) }
    }

    public func upsert(_ rows: [EpisodeWatched]) async throws -> [EpisodeWatched] {
        if yieldsBeforeSaving { await Task.yield() }
        if let failure { throw failure }
        if rows.contains(where: { failingEpisodes.contains($0.key) }) { throw TestError() }
        upserted.append(rows)
        let keys = Set(rows.map(\.key))
        episodes = rows + episodes.filter { !(keys.contains($0.key) && $0.showID == rows.first?.showID) }
        return rows
    }

    public func importEpisodes(_ rows: [EpisodeWatched]) async throws -> Int {
        if let failure { throw failure }
        let identity = { (row: EpisodeWatched) in "\(row.userID) \(row.showID) \(row.seasonNumber) \(row.episodeNumber)" }
        let logged = Set(episodes.map(identity))
        let new = rows.filter { !logged.contains(identity($0)) }
        imported.append(rows)
        episodes += new
        return new.count
    }

    public func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws {
        if let failure { throw failure }
        if let deleteFailure { throw deleteFailure }
        deleted.append(episodes)
        let keys = Set(episodes)
        self.episodes.removeAll { $0.showID == showID && keys.contains($0.key) }
    }

    public func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary] {
        if let failure { throw failure }
        return summaries.filter { $0.userID == userID }
    }

    public func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary] {
        if let failure { throw failure }
        return []
    }
}
