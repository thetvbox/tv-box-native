import Foundation
import TVBoxData

public final class FakeReactionsBackend: ReactionsBackend, @unchecked Sendable {
    public var rows: [ActivityReaction] = []
    public var failure: (any Error)?
    public var readFailure: (any Error)?
    public private(set) var reacted: [ActivityReaction] = []
    public private(set) var removed: [ReactionTarget] = []

    public init() {}

    public func fetchAll(limit: Int) async throws -> [ActivityReaction] {
        if let readFailure { throw readFailure }
        return Array(rows.prefix(limit))
    }

    public func react(_ reaction: ActivityReaction) async throws {
        if let failure { throw failure }
        reacted.append(reaction)
    }

    public func removeReaction(on target: ReactionTarget, userID: UUID) async throws {
        if let failure { throw failure }
        removed.append(target)
    }
}
