import Foundation

/// Reads and changes who follows whom.
public nonisolated protocol FollowsBackend: Sendable {
    /// The people a member follows, most recently followed first.
    func fetchFollowing(userID: UUID) async throws -> [Follow]
    /// The people following a member, most recently followed first.
    func fetchFollowers(userID: UUID) async throws -> [Follow]
    /// Everyone the given members follow, most recent first.
    func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow]
    /// Follows someone open to anyone, or asks to; the answer says which.
    func ask(toFollow memberID: UUID) async throws -> FollowState
    func unfollow(followerID: UUID, followedID: UUID) async throws
    /// The people the member has asked and who haven't let them in.
    func fetchAsked() async throws -> [UUID]
    /// The people waiting for the member's answer, newest first.
    func fetchRequests() async throws -> [Member]
    func takeBackRequest(to memberID: UUID) async throws
    /// Lets someone in or turns them down.
    func answerRequest(from memberID: UUID, accept: Bool) async throws
    /// Stops someone following the member, without telling them.
    func removeFollower(_ memberID: UUID) async throws
    /// Someone's followers or the people they follow, for those who can see them.
    func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member]
}

/// Reads members: the ones the signed-in member knows, and anyone else by name.
public nonisolated protocol MembersBackend: Sendable {
    /// Everyone the member knows, by username: who they follow, who follows them, and who asked.
    func fetchAll() async throws -> [Member]
    /// The people whose username or name starts with what was typed, the closest first.
    func find(_ query: String) async throws -> [Member]
    /// Someone by username, as a link or a notification names them; nil when there's nobody to show.
    func fetchCard(username: String) async throws -> MemberCard?
}

/// Reads what TV Box as a whole is watching.
public nonisolated protocol PopularShowsBackend: Sendable {
    /// This week's most watched shows in order, or none while too few members watch the same ones.
    func fetchPopular() async throws -> [PopularShow]
}
