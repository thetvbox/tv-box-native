import Foundation
import TVBoxData

/// In-memory follows; it can be told to fail, or to hold follows and unfollows at a gate.
public final class FakeFollowsBackend: FollowsBackend, @unchecked Sendable {
    public var follows: [Follow]
    public var failure: (any Error)?
    public var gate: AsyncGate?
    public private(set) var unfollowed: [UUID] = []

    public init(follows: [Follow] = []) {
        self.follows = follows
    }

    public func fetchFollowing(userID: UUID) async throws -> [Follow] {
        if let failure { throw failure }
        return follows.filter { $0.followerID == userID }
    }

    public func fetchFollowers(userID: UUID) async throws -> [Follow] {
        if let failure { throw failure }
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

/// A fixed member directory; it can be told to fail.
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
