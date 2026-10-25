import Foundation

/// Reads and writes logged rewatches.
public nonisolated protocol RewatchBackend: Sendable {
    func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch]
    func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch]
    func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch
    func delete(id: UUID) async throws
}

public extension RewatchBackend {
    func fetchRecent(userID: UUID) async throws -> [ShowRewatch] {
        try await fetchRecent(userID: userID, limit: DataLimits.activityFetch)
    }
}
