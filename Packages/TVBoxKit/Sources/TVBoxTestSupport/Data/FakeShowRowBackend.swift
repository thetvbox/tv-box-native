import Foundation
import TVBoxData

/// In-memory backend for one kind of per-show row; it can be told to fail or to wait.
public final class FakeShowRowBackend<Row: TrackedShowRow>: ShowRowBackend, @unchecked Sendable {
    public var rows: [Row]
    public var failure: (any Error)?
    public var gate: AsyncGate?
    public var upsertResult: Row?

    public private(set) var upserted: [Row] = []
    public private(set) var deleted: [Int] = []

    public init(rows: [Row] = []) {
        self.rows = rows
    }

    public func fetch(userID: UUID, limit: Int) async throws -> [Row] {
        if let failure { throw failure }
        return rows.filter { $0.userID == userID }
    }

    public func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        if let failure { throw failure }
        return rows.first { $0.userID == userID && $0.showID == showID }
    }

    public func fetchForShow(showID: Int) async throws -> [WithUser<Row>] {
        if let failure { throw failure }
        return rows.filter { $0.showID == showID }.map { WithUser(row: $0, username: "ada") }
    }

    public func fetchAllUsers(limit: Int) async throws -> [WithUser<Row>] {
        if let failure { throw failure }
        return rows.map { WithUser(row: $0, username: "ada") }
    }

    public func upsert(_ row: Row) async throws -> Row {
        await gate?.wait()
        if let failure { throw failure }
        upserted.append(row)
        return upsertResult ?? row
    }

    public func delete(userID: UUID, showID: Int) async throws {
        await gate?.wait()
        if let failure { throw failure }
        deleted.append(showID)
    }
}
