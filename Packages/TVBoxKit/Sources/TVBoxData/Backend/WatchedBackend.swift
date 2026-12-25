import Foundation

/// Reads and writes the episodes a user has watched.
public nonisolated protocol WatchedBackend: Sendable {
    func fetch(userID: UUID, showID: Int, limit: Int) async throws -> [EpisodeWatched]
    /// The episodes of several shows in one read, each show's in the order `fetch` gives them.
    func fetch(userID: UUID, showIDs: [Int], limit: Int) async throws -> [EpisodeWatched]
    func fetchRecent(userID: UUID, datedOnly: Bool, limit: Int) async throws -> [EpisodeWatched]
    func fetchEpisodeAllUsers(showID: Int, episode: EpisodeKey) async throws -> [WithUser<EpisodeWatched>]
    func upsert(_ rows: [EpisodeWatched]) async throws -> [EpisodeWatched]
    func delete(userID: UUID, showID: Int, episodes: [EpisodeKey]) async throws
    func fetchShowSummaries(userID: UUID) async throws -> [ShowWatchSummary]
    func fetchShowSummariesAllUsers(limit: Int) async throws -> [ShowWatchSummary]
    func fetchUndatedSummaries(userID: UUID) async throws -> [UndatedShowWatchSummary]
    /// Adds history from another tracker, leaving episodes already logged as they are; returns how many were new.
    func importEpisodes(_ rows: [EpisodeWatched]) async throws -> Int
}

public extension WatchedBackend {
    func fetch(userID: UUID, showID: Int) async throws -> [EpisodeWatched] {
        try await fetch(userID: userID, showID: showID, limit: DataLimits.activityFetch)
    }

    func fetch(userID: UUID, showIDs: [Int]) async throws -> [EpisodeWatched] {
        try await fetch(userID: userID, showIDs: showIDs, limit: DataLimits.activityFetch * showIDs.count)
    }

    func fetchRecent(userID: UUID, datedOnly: Bool = false) async throws -> [EpisodeWatched] {
        try await fetchRecent(userID: userID, datedOnly: datedOnly, limit: DataLimits.activityFetch)
    }

    func fetchShowSummariesAllUsers() async throws -> [ShowWatchSummary] {
        try await fetchShowSummariesAllUsers(limit: DataLimits.activityFetch)
    }
}
