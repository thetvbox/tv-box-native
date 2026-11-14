import Foundation

/// Reads and changes who follows whom.
public nonisolated protocol FollowsBackend: Sendable {
    /// The people a member follows, most recently followed first.
    func fetchFollowing(userID: UUID) async throws -> [Follow]
    /// The people following a member, most recently followed first.
    func fetchFollowers(userID: UUID) async throws -> [Follow]
    /// Every follow in the group, most recent first, up to `limit`.
    func fetchAll(limit: Int) async throws -> [Follow]
    func follow(_ follow: Follow) async throws -> Follow
    func unfollow(followerID: UUID, followedID: UUID) async throws
}

/// Reads the group's members.
public nonisolated protocol MembersBackend: Sendable {
    /// Every member, by username.
    func fetchAll() async throws -> [Member]
}
