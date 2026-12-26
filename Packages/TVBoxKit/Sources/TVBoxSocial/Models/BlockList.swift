import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// The members the signed-in member has blocked, shared by every profile and Settings, and the reports they file.
@MainActor
@Observable
public final class BlockList {
    public private(set) var blocked: Set<UUID> = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    /// Why the last block, unblock, or report didn't go through.
    public private(set) var saveError: String?

    @ObservationIgnored private let backend: any MemberSafetyBackend
    @ObservationIgnored private let userID: UUID

    public init(backend: any MemberSafetyBackend, userID: UUID) {
        self.backend = backend
        self.userID = userID
    }

    /// Reads who's blocked the first time, or again after a failure.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        do {
            blocked = Set(try await backend.fetchBlocked(by: userID))
            loadError = nil
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            phase = .idle
        } catch {
            loadError = DataError.message(for: error)
            phase.fail()
        }
    }

    public func isBlocked(_ memberID: UUID) -> Bool {
        blocked.contains(memberID)
    }

    /// Blocks a member, which ends their follows both ways and hides each one's activity from the other.
    @discardableResult
    public func block(_ memberID: UUID) async -> Bool {
        await save { try await $0.block(memberID, by: $1) } then: { $0.blocked.insert(memberID) }
    }

    @discardableResult
    public func unblock(_ memberID: UUID) async -> Bool {
        await save { try await $0.unblock(memberID, by: $1) } then: { $0.blocked.remove(memberID) }
    }

    /// Files a report for the developer to review, with whatever the member added, trimmed to what the database holds.
    @discardableResult
    public func report(_ memberID: UUID, reason: MemberReportReason, details: String) async -> Bool {
        let trimmed = details.trimmed(to: SocialConstants.reportDetailsLimit)
        return await save { backend, _ in
            try await backend.report(memberID, reason: reason, details: trimmed.isEmpty ? nil : trimmed)
        } then: { _ in }
    }

    public func dismissSaveError() {
        saveError = nil
    }

    private func save(
        _ change: (any MemberSafetyBackend, UUID) async throws -> Void,
        then apply: (BlockList) -> Void
    ) async -> Bool {
        saveError = nil
        do {
            try await change(backend, userID)
            apply(self)
            return true
        } catch {
            saveError = DataError.message(for: error)
            return false
        }
    }
}
