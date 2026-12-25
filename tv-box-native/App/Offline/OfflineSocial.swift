import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// Follows kept in memory for UI tests.
nonisolated final class OfflineFollowsBackend: FollowsBackend {
    private let rows: Mutex<[Follow]>
    private let faults: OfflineFaults

    init(rows: [Follow] = [], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.rows = Mutex(rows)
    }

    func fetchFollowing(userID: UUID) async throws -> [Follow] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.followerID == userID }.sorted { $0.createdAt > $1.createdAt } }
    }

    func fetchFollowers(userID: UUID) async throws -> [Follow] {
        try await faults.failIfAsked()
        return rows.withLock { $0.filter { $0.followedID == userID }.sorted { $0.createdAt > $1.createdAt } }
    }

    func follow(_ follow: Follow) async throws -> Follow {
        try await faults.failIfAsked()
        rows.withLock { stored in
            stored.removeAll { $0.followerID == follow.followerID && $0.followedID == follow.followedID }
            stored.append(follow)
        }
        return follow
    }

    func unfollow(followerID: UUID, followedID: UUID) async throws {
        try await faults.failIfAsked()
        return rows.withLock { $0.removeAll { $0.followerID == followerID && $0.followedID == followedID } }
    }

    /// Ends any follow between two members, either way, as a block does in the database.
    func endFollows(between first: UUID, and second: UUID) {
        rows.withLock { $0.removeAll { Set([$0.followerID, $0.followedID]) == Set([first, second]) } }
    }

    func fetchAll(limit: Int) async throws -> [Follow] {
        try await faults.failIfAsked()
        return rows.withLock { Array($0.sorted { $0.createdAt > $1.createdAt }.prefix(limit)) }
    }
}

/// The group's members as UI tests see them.
nonisolated struct OfflineMembersBackend: MembersBackend {
    let members: [Member]
    let faults: OfflineFaults

    func fetchAll() async throws -> [Member] {
        try await faults.failIfAsked()
        return members.sorted { $0.username < $1.username }
    }
}

/// The `watching` scenario's people: Ada follows you, you follow Grace, and Linus is someone you haven't met yet.
nonisolated enum OfflineSocialSeeds {
    private typealias Person = OfflineConstants.People

    static func members(now: Date) -> [Member] {
        let you = AppUser.sample()
        return [
            member(you.id, you.username, first: you.firstName, last: you.lastName, now: now),
            member(Person.ada, Person.adaUsername, first: SampleNames.person("Ada"), last: "Lovelace", now: now),
            member(Person.grace, Person.graceUsername, first: SampleNames.person("Grace"), last: "Hopper", now: now),
            member(Person.linus, Person.linusUsername, first: SampleNames.person("Linus"), last: nil, now: now)
        ].compactMap(\.self)
    }

    /// Every member's username by id, as the database joins them onto group rows.
    static var usernames: [UUID: String] {
        [
            AppUser.sample().id: AppUser.sample().username,
            Person.ada: Person.adaUsername,
            Person.grace: Person.graceUsername,
            Person.linus: Person.linusUsername
        ]
    }

    static func follows(now: Date) -> [Follow] {
        let you = AppUser.sample().id
        let followedAt = now.addingTimeInterval(-Person.followedDaysAgo * OfflineConstants.Watching.secondsPerDay)
        let graceFollowedAt = now.addingTimeInterval(-Person.graceFollowedLinusHoursAgo * OfflineConstants.secondsPerHour)
        return [
            Follow.draft(follower: Person.ada, followed: you, at: followedAt),
            Follow.draft(follower: you, followed: Person.grace, at: followedAt),
            Follow.draft(follower: Person.grace, followed: Person.linus, at: graceFollowedAt)
        ]
    }

    private static func member(_ id: UUID, _ username: String, first: String?, last: String?, now: Date) -> Member? {
        OfflineRows.decode(Member.self, [
            "id": id.uuidString, "username": username, "first_name": first as Any? ?? NSNull(), "last_name": last as Any? ?? NSNull(),
            "preferred_name": NSNull(), "avatar_path": OfflinePictures.path(of: username) as Any? ?? NSNull(),
            "created_at": OfflineRows.timestamp(now)
        ])
    }
}
