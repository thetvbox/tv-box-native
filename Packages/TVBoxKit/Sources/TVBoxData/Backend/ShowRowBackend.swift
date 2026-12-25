import Foundation

/// Reads and writes one kind of per-user, per-show row (watchlist, dropped, started, dismissed, ratings).
public nonisolated protocol ShowRowBackend<Row>: Sendable {
    associatedtype Row: TrackedShowRow

    func fetch(userID: UUID, limit: Int) async throws -> [Row]
    func fetchOne(userID: UUID, showID: Int) async throws -> Row?
    /// Everyone's rows for the shows.
    func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>]
    func fetchAllUsers(limit: Int) async throws -> [WithUser<Row>]
    func upsert(_ row: Row) async throws -> Row
    func delete(userID: UUID, showID: Int) async throws
}

public extension ShowRowBackend {
    func fetch(userID: UUID) async throws -> [Row] {
        try await fetch(userID: userID, limit: DataLimits.activityFetch)
    }

    func fetchAllUsers() async throws -> [WithUser<Row>] {
        try await fetchAllUsers(limit: DataLimits.activityFetch)
    }
}
