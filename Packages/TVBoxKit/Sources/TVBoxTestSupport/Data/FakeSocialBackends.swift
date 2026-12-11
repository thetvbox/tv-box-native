import Foundation
import TVBoxData

public final class FakeFollowsBackend: FollowsBackend, @unchecked Sendable {
    public var follows: [Follow]
    public var failure: (any Error)?
    public var ownFollowsFailure: (any Error)?
    public var gate: AsyncGate?
    public private(set) var unfollowed: [UUID] = []

    public init(follows: [Follow] = []) {
        self.follows = follows
    }

    public func fetchFollowing(userID: UUID) async throws -> [Follow] {
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return follows.filter { $0.followerID == userID }
    }

    public func fetchFollowers(userID: UUID) async throws -> [Follow] {
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return follows.filter { $0.followedID == userID }
    }

    public func fetchAll(limit: Int) async throws -> [Follow] {
        if let failure { throw failure }
        return Array(follows.prefix(limit))
    }

    public func follow(_ follow: Follow) async throws -> Follow {
        await gate?.wait()
        if let failure { throw failure }
        follows.insert(follow, at: 0)
        return follow
    }

    public func unfollow(followerID: UUID, followedID: UUID) async throws {
        await gate?.wait()
        if let failure { throw failure }
        unfollowed.append(followedID)
        follows.removeAll { $0.followerID == followerID && $0.followedID == followedID }
    }
}

public final class FakeMembersBackend: MembersBackend, @unchecked Sendable {
    public var members: [Member]
    public var failure: (any Error)?

    public init(members: [Member] = []) {
        self.members = members
    }

    public func fetchAll() async throws -> [Member] {
        if let failure { throw failure }
        return members
    }
}

public final class FakeMemberSafetyBackend: MemberSafetyBackend, @unchecked Sendable {
    public var blocked: [UUID]
    public var failure: (any Error)?
    public private(set) var reports: [FakeMemberReport] = []

    public init(blocked: [UUID] = []) {
        self.blocked = blocked
    }

    public func fetchBlocked(by userID: UUID) async throws -> [UUID] {
        if let failure { throw failure }
        return blocked
    }

    public func block(_ memberID: UUID, by userID: UUID) async throws {
        if let failure { throw failure }
        blocked.append(memberID)
    }

    public func unblock(_ memberID: UUID, by userID: UUID) async throws {
        if let failure { throw failure }
        blocked.removeAll { $0 == memberID }
    }

    public func report(_ memberID: UUID, reason: MemberReportReason, details: String?) async throws {
        if let failure { throw failure }
        reports.append(FakeMemberReport(memberID: memberID, reason: reason, details: details))
    }
}

/// A report the fake backend was sent.
public struct FakeMemberReport: Sendable {
    public let memberID: UUID
    public let reason: MemberReportReason
    public let details: String?
}
