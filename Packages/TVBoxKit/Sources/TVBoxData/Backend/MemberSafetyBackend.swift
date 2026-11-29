import Foundation

/// Why a member is being reported, as the developer reviews it.
public nonisolated enum MemberReportReason: String, CaseIterable, Sendable {
    case harassment
    case inappropriate
    case spam
    case other
}

/// Blocks and reports between members: a block hides each one's activity from the other and ends their follows.
public nonisolated protocol MemberSafetyBackend: Sendable {
    /// The members someone has blocked.
    func fetchBlocked(by userID: UUID) async throws -> [UUID]
    func block(_ memberID: UUID, by userID: UUID) async throws
    func unblock(_ memberID: UUID, by userID: UUID) async throws
    /// Files a report for the developer to review; the reporter is the signed-in member.
    func report(_ memberID: UUID, reason: MemberReportReason, details: String?) async throws
}
