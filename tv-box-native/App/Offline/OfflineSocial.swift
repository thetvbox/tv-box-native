import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// Follows kept in memory for UI tests.
nonisolated final class OfflineFollowsBackend: FollowsBackend {
    private let rows: Mutex<[Follow]>

    init(rows: [Follow] = []) {
        self.rows = Mutex(rows)
    }

    func fetchFollowing(userID: UUID) async throws -> [Follow] {
        rows.withLock { $0.filter { $0.followerID == userID }.sorted { $0.createdAt > $1.createdAt } }
    }

    func fetchFollowers(userID: UUID) async throws -> [Follow] {
        rows.withLock { $0.filter { $0.followedID == userID }.sorted { $0.createdAt > $1.createdAt } }
    }

    func follow(_ follow: Follow) async throws -> Follow {
        rows.withLock { stored in
            stored.removeAll { $0.followerID == follow.followerID && $0.followedID == follow.followedID }
            stored.append(follow)
        }
        return follow
    }

    func unfollow(followerID: UUID, followedID: UUID) async throws {
        rows.withLock { $0.removeAll { $0.followerID == followerID && $0.followedID == followedID } }
    }
}

/// The group's members as UI tests see them.
nonisolated struct OfflineMembersBackend: MembersBackend {
    let members: [Member]

    func fetchAll() async throws -> [Member] {
        members.sorted { $0.username < $1.username }
    }
}

/// The `watching` scenario's people: Ada follows you, you follow Grace, and Linus is someone you haven't met yet.
nonisolated enum OfflineSocialSeeds {
    private typealias Person = OfflineConstants.People

    static func members(now: Date) -> [Member] {
        let you = AppUser.sample()
        return [
            member(you.id, you.username, first: you.firstName, last: you.lastName, now: now),
            member(Person.ada, OfflineConstants.groupUsername, first: "Ada", last: "Lovelace", now: now),
            member(Person.grace, Person.graceUsername, first: "Grace", last: "Hopper", now: now),
            member(Person.linus, Person.linusUsername, first: "Linus", last: nil, now: now)
        ].compactMap(\.self)
    }

    static func follows(now: Date) -> [Follow] {
        let you = AppUser.sample().id
        return [
            Follow.draft(follower: Person.ada, followed: you, at: now),
            Follow.draft(follower: you, followed: Person.grace, at: now)
        ]
    }

    private static func member(_ id: UUID, _ username: String, first: String?, last: String?, now: Date) -> Member? {
        OfflineRows.decode(Member.self, [
            "id": id.uuidString, "username": username, "first_name": first as Any? ?? NSNull(), "last_name": last as Any? ?? NSNull(),
            "preferred_name": NSNull(), "avatar_path": NSNull(), "created_at": OfflineRows.timestamp(now)
        ])
    }
}
