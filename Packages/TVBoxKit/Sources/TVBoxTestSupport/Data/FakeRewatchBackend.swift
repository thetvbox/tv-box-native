import Foundation
import TVBoxData

/// In-memory rewatch backend; it can be told to fail.
public final class FakeRewatchBackend: RewatchBackend, @unchecked Sendable {
    public var rewatches: [ShowRewatch]
    public var failure: (any Error)?
    public var insertResult: ShowRewatch?

    public private(set) var inserted: [ShowRewatch] = []
    public private(set) var deleted: [UUID] = []

    public init(rewatches: [ShowRewatch] = []) {
        self.rewatches = rewatches
    }

    public func fetch(userID: UUID, showID: Int) async throws -> [ShowRewatch] {
        if let failure { throw failure }
        return rewatches.filter { $0.userID == userID && $0.showID == showID }
    }

    public func fetchRecent(userID: UUID, limit: Int) async throws -> [ShowRewatch] {
        if let failure { throw failure }
        return rewatches.filter { $0.userID == userID }
    }

    public func insert(_ rewatch: ShowRewatch) async throws -> ShowRewatch {
        if let failure { throw failure }
        inserted.append(rewatch)
        return insertResult ?? rewatch
    }

    public func delete(id: UUID) async throws {
        if let failure { throw failure }
        deleted.append(id)
    }
}
