import Foundation
import Synchronization
import TVBoxCore
import TVBoxData

/// Follows and the requests for them kept in memory for UI tests.
nonisolated final class OfflineFollowsBackend: FollowsBackend {
    /// Everything the server would keep about who follows and asks whom.
    struct Rows {
        var follows: [Follow] = []
        var asked: [UUID] = []
        var requests: [Member] = []
    }

    private let rows: Mutex<Rows>
    private let people: [Member]
    private let faults: OfflineFaults

    init(rows: Rows = Rows(), people: [Member] = [], faults: OfflineFaults = OfflineFaults()) {
        self.faults = faults
        self.people = people
        self.rows = Mutex(rows)
    }

    func fetchFollowing(userID: UUID) async throws -> [Follow] {
        try await faults.failIfAsked()
        return follows { $0.followerID == userID }
    }

    func fetchFollowers(userID: UUID) async throws -> [Follow] {
        try await faults.failIfAsked()
        return follows { $0.followedID == userID }
    }

    func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow] {
        try await faults.failIfAsked()
        return follows { memberIDs.contains($0.followerID) }
    }

    func ask(toFollow memberID: UUID) async throws -> FollowState {
        try await faults.failIfAsked()
        let isOpen = people.contains { $0.id == memberID && $0.isOpen }
        rows.withLock { stored in
            if isOpen {
                stored.follows.append(Follow.draft(follower: AppUser.sample().id, followed: memberID, at: .now))
            } else {
                stored.asked.append(memberID)
            }
        }
        return isOpen ? .following : .requested
    }

    func unfollow(followerID: UUID, followedID: UUID) async throws {
        try await faults.failIfAsked()
        rows.withLock { $0.follows.removeAll { $0.followerID == followerID && $0.followedID == followedID } }
    }

    func fetchAsked() async throws -> [UUID] {
        try await faults.failIfAsked()
        return rows.withLock { $0.asked }
    }

    func fetchRequests() async throws -> [Member] {
        try await faults.failIfAsked()
        return rows.withLock { $0.requests }
    }

    func takeBackRequest(to memberID: UUID) async throws {
        try await faults.failIfAsked()
        rows.withLock { $0.asked.removeAll { $0 == memberID } }
    }

    func answerRequest(from memberID: UUID, accept: Bool) async throws {
        try await faults.failIfAsked()
        rows.withLock { stored in
            stored.requests.removeAll { $0.id == memberID }
            if accept { stored.follows.append(Follow.draft(follower: memberID, followed: AppUser.sample().id, at: .now)) }
        }
    }

    func removeFollower(_ memberID: UUID) async throws {
        try await faults.failIfAsked()
        rows.withLock { $0.follows.removeAll { $0.followerID == memberID && $0.followedID == AppUser.sample().id } }
    }

    func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member] {
        try await faults.failIfAsked()
        let ids = follows { followers ? $0.followedID == memberID : $0.followerID == memberID }
            .map { followers ? $0.followerID : $0.followedID }
        return ids.compactMap { id in people.first { $0.id == id } }
    }

    /// Ends any follow or request between two members, either way, as a block does in the database.
    func endFollows(between first: UUID, and second: UUID) {
        rows.withLock { stored in
            stored.follows.removeAll { Set([$0.followerID, $0.followedID]) == Set([first, second]) }
            stored.asked.removeAll { $0 == second }
            stored.requests.removeAll { $0.id == second }
        }
    }

    /// Whether the signed-in member is let in to see someone.
    func isFollowed(_ memberID: UUID) -> Bool {
        !follows { $0.followerID == AppUser.sample().id && $0.followedID == memberID }.isEmpty
    }

    /// Everyone who follows the signed-in member, is followed, or is asking or asked.
    var known: Set<UUID> {
        let you = AppUser.sample().id
        return rows.withLock { stored in
            Set(stored.follows.filter { $0.followerID == you }.map(\.followedID))
                .union(stored.follows.filter { $0.followedID == you }.map(\.followerID))
                .union(stored.asked)
                .union(stored.requests.map(\.id))
        }
    }

    private func follows(where matches: (Follow) -> Bool) -> [Follow] {
        rows.withLock { $0.follows.filter(matches).sorted { $0.createdAt > $1.createdAt } }
    }
}

/// Members as UI tests see them: the ones known, and anyone else only by searching or by username.
nonisolated struct OfflineMembersBackend: MembersBackend {
    let people: [Member]
    let follows: OfflineFollowsBackend
    let faults: OfflineFaults

    func fetchAll() async throws -> [Member] {
        try await faults.failIfAsked()
        let known = follows.known
        return people
            .filter { $0.isOpen || known.contains($0.id) || $0.id == AppUser.sample().id }
            .sorted { $0.username < $1.username }
    }

    func find(_ query: String) async throws -> [Member] {
        try await faults.failIfAsked()
        return people.filter { member in
            guard member.id != AppUser.sample().id else { return false }
            return [member.username, member.nameForDisplay].contains { $0.lowercased().hasPrefix(query.lowercased()) }
        }
    }

    func fetchCard(username: String) async throws -> MemberCard? {
        try await faults.failIfAsked()
        guard let member = people.first(where: { $0.username == username }) else { return nil }
        return MemberCard(
            member: member, canSee: member.isOpen || follows.isFollowed(member.id),
            followerCount: try await follows.fetchFollowers(userID: member.id).count,
            followingCount: try await follows.fetchFollowing(userID: member.id).count
        )
    }
}

/// What everyone is watching, for UI tests, or nothing yet in every scenario but `watching`.
nonisolated struct OfflinePopularShowsBackend: PopularShowsBackend {
    let seeded: Bool
    let faults: OfflineFaults

    func fetchPopular() async throws -> [PopularShow] {
        try await faults.failIfAsked()
        guard seeded else { return [] }
        typealias Popular = OfflineConstants.Popular
        return Popular.shows.enumerated().map { index, show in
            PopularShow(
                rank: index + 1, showID: show.id, name: SampleNames.show(show.name),
                posterPath: OfflineRows.tourPoster(show.id), memberCount: Popular.most - index * Popular.step
            )
        }
    }
}

/// Who can see what the member watches, kept in memory for UI tests.
nonisolated final class OfflinePrivacyBackend: PrivacyBackend {
    private let stored = Mutex(MemberPrivacy())
    private let faults: OfflineFaults

    init(faults: OfflineFaults) {
        self.faults = faults
    }

    func fetch(userID: UUID) async throws -> MemberPrivacy {
        try await faults.failIfAsked("Privacy")
        return stored.withLock { $0 }
    }

    func save(_ privacy: MemberPrivacy, userID: UUID) async throws {
        try await faults.failIfAsked("Privacy")
        stored.withLock { $0 = privacy }
    }
}

/// The `watching` scenario's people: Ada, open to anyone, follows you, you follow Grace, and Linus and Katherine are private.
nonisolated enum OfflineSocialSeeds {
    private typealias Person = OfflineConstants.People

    static func members(now: Date) -> [Member] {
        let you = AppUser.sample()
        return [
            member(you.id, you.username, first: you.firstName, last: you.lastName, now: now),
            member(Person.ada, Person.adaUsername, first: SampleNames.person("Ada"), last: "Lovelace", isOpen: true, now: now),
            member(Person.grace, Person.graceUsername, first: SampleNames.person("Grace"), last: "Hopper", now: now),
            member(Person.linus, Person.linusUsername, first: SampleNames.person("Linus"), last: nil, now: now),
            member(Person.katherine, Person.katherineUsername, first: SampleNames.person("Katherine"), last: nil, now: now)
        ].compactMap(\.self)
    }

    /// Every member's username by id, as the database joins them onto group rows.
    static var usernames: [UUID: String] {
        [
            AppUser.sample().id: AppUser.sample().username,
            Person.ada: Person.adaUsername,
            Person.grace: Person.graceUsername,
            Person.linus: Person.linusUsername,
            Person.katherine: Person.katherineUsername
        ]
    }

    /// The follows, and with `-uitest-requests` someone asking to follow you and someone you've asked.
    static func rows(now: Date) -> OfflineFollowsBackend.Rows {
        let asks = ProcessInfo.processInfo.arguments.contains(UITestArgument.requests)
        return OfflineFollowsBackend.Rows(
            follows: follows(now: now),
            asked: asks ? [Person.linus] : [],
            requests: asks ? members(now: now).filter { $0.id == Person.katherine } : []
        )
    }

    private static func follows(now: Date) -> [Follow] {
        let you = AppUser.sample().id
        let followedAt = now.addingTimeInterval(-Person.followedDaysAgo * DataLimits.secondsPerDay)
        let arguments = ProcessInfo.processInfo.arguments
        let friends = arguments.contains(UITestArgument.crowd)
            ? OfflineCrowdSeeds.followed : arguments.contains(UITestArgument.friends) ? [Person.ada] : []
        let graceFollowedAt = now.addingTimeInterval(-Person.graceFollowedAdaHoursAgo * OfflineConstants.secondsPerHour)
        return [
            Follow.draft(follower: Person.ada, followed: you, at: followedAt),
            Follow.draft(follower: you, followed: Person.grace, at: followedAt),
            Follow.draft(follower: Person.grace, followed: Person.ada, at: graceFollowedAt)
        ] + friends.map { Follow.draft(follower: you, followed: $0, at: followedAt) }
    }

    private static func member(_ id: UUID, _ username: String, first: String?, last: String?, isOpen: Bool = false, now: Date) -> Member? {
        OfflineRows.decode(Member.self, [
            "id": id.uuidString, "username": username, "first_name": first as Any? ?? NSNull(), "last_name": last as Any? ?? NSNull(),
            "preferred_name": NSNull(), "is_open": isOpen, "avatar_path": OfflinePictures.path(of: username) as Any? ?? NSNull(),
            "created_at": OfflineRows.timestamp(now)
        ])
    }
}
