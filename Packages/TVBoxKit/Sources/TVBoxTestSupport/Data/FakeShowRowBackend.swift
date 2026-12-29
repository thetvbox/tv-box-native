import Foundation
import TVBoxData

public final class FakeShowRowBackend<Row: TrackedShowRow>: ShowRowBackend, @unchecked Sendable {
    public var rows: [Row]
    public var failure: (any Error)?
    public var gate: AsyncGate?
    /// Holds reads, rather than saves, until it opens.
    public var fetchGate: AsyncGate?
    public var upsertResult: Row?

    /// How many times a member's rows were read.
    public private(set) var fetches = 0
    public private(set) var upserted: [Row] = []
    public private(set) var deleted: [Int] = []

    public init(rows: [Row] = []) {
        self.rows = rows
    }

    public func fetch(userID: UUID, limit: Int) async throws -> [Row] {
        fetches += 1
        let answer = rows.filter { $0.userID == userID }
        await fetchGate?.wait()
        if let failure { throw failure }
        return answer
    }

    public func fetchOne(userID: UUID, showID: Int) async throws -> Row? {
        if let failure { throw failure }
        return rows.first { $0.userID == userID && $0.showID == showID }
    }

    public func fetchForShows(showIDs: [Int]) async throws -> [WithUser<Row>] {
        if let failure { throw failure }
        return rows.filter { showIDs.contains($0.showID) }.map { WithUser(row: $0, username: "ada") }
    }

    public func fetch(ofMembers memberIDs: [UUID]) async throws -> [WithUser<Row>] {
        if let failure { throw failure }
        return rows.filter { memberIDs.contains($0.userID) }.map { WithUser(row: $0, username: "ada") }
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
