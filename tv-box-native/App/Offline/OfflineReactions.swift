import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// Reactions kept in memory for UI tests, starting with Grace's fire on Ada finishing Andor.
nonisolated final class OfflineReactionsBackend: ReactionsBackend {
    private typealias Person = OfflineConstants.People
    private let rows: Mutex<[ActivityReaction]>
    private let faults: OfflineFaults

    init(seeded: Bool, faults: OfflineFaults) {
        let andor = ReactionTarget(userID: Person.ada, key: "show-\(OfflineConstants.Watching.andor)")
        rows = Mutex(seeded ? [ActivityReaction(target: andor, userID: Person.grace, emoji: .fire)] : [])
        self.faults = faults
    }

    func fetchAll(limit: Int) async throws -> [ActivityReaction] {
        try await faults.failIfAsked()
        return rows.withLock { Array($0.prefix(limit)) }
    }

    func react(_ reaction: ActivityReaction) async throws {
        try await faults.failIfAsked()
        rows.withLock { stored in
            stored.removeAll { $0.target == reaction.target && $0.userID == reaction.userID }
            stored.insert(reaction, at: 0)
        }
    }

    func removeReaction(on target: ReactionTarget, userID: UUID) async throws {
        try await faults.failIfAsked()
        rows.withLock { $0.removeAll { $0.target == target && $0.userID == userID } }
    }
}
