import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// Blocks kept in memory, ending follows as the database does, and reports dropped, for UI tests.
nonisolated final class OfflineMemberSafetyBackend: MemberSafetyBackend {
    private let blocked = Mutex<Set<UUID>>([])
    private let follows: OfflineFollowsBackend
    private let faults: OfflineFaults

    init(follows: OfflineFollowsBackend, faults: OfflineFaults) {
        self.follows = follows
        self.faults = faults
    }

    func fetchBlocked(by userID: UUID) async throws -> [UUID] {
        try await faults.failIfAsked()
        return blocked.withLock { Array($0) }
    }

    func block(_ memberID: UUID, by userID: UUID) async throws {
        try await faults.failIfAsked()
        blocked.withLock { _ = $0.insert(memberID) }
        follows.endFollows(between: userID, and: memberID)
    }

    func unblock(_ memberID: UUID, by userID: UUID) async throws {
        try await faults.failIfAsked()
        blocked.withLock { _ = $0.remove(memberID) }
    }

    func report(_ memberID: UUID, reason: MemberReportReason, details: String?) async throws {
        try await faults.failIfAsked()
    }
}
