import Foundation
import TVBoxData

public final class FakeFollowsBackend: FollowsBackend, @unchecked Sendable {
    public var follows: [Follow]
    public var failure: (any Error)?
    public var ownFollowsFailure: (any Error)?
    public var gate: AsyncGate?
    /// How many times who's followed was read.
    public private(set) var followingReads = 0
    public private(set) var unfollowed: [UUID] = []
    /// Who lets anyone follow them; everyone else is asked.
    public var open: Set<UUID> = []
    public var asked: [UUID] = []
    public var requests: [Member] = []
    public var lists: [UUID: [Member]] = [:]
    public private(set) var asks: [UUID] = []
    public private(set) var answers: [UUID: Bool] = [:]

    public init(follows: [Follow] = []) {
        self.follows = follows
    }

    public func fetchFollowing(userID: UUID) async throws -> [Follow] {
        followingReads += 1
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return follows.filter { $0.followerID == userID }
    }

    public func fetchFollowers(userID: UUID) async throws -> [Follow] {
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return follows.filter { $0.followedID == userID }
    }

    public func fetchFollowing(ofMembers memberIDs: [UUID]) async throws -> [Follow] {
        if let failure { throw failure }
        return follows.filter { memberIDs.contains($0.followerID) }
    }

    public func ask(toFollow memberID: UUID) async throws -> FollowState {
        await gate?.wait()
        if let failure { throw failure }
        asks.append(memberID)
        guard open.contains(memberID) else {
            asked.append(memberID)
            return .requested
        }
        follows.insert(Follow.draft(follower: DataFixtures.userID, followed: memberID, at: .now), at: 0)
        return .following
    }

    public func fetchAsked() async throws -> [UUID] {
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return asked
    }

    public func fetchRequests() async throws -> [Member] {
        if let failure = failure ?? ownFollowsFailure { throw failure }
        return requests
    }

    public func takeBackRequest(to memberID: UUID) async throws {
        await gate?.wait()
        if let failure { throw failure }
        asked.removeAll { $0 == memberID }
    }

    public func answerRequest(from memberID: UUID, accept: Bool) async throws {
        await gate?.wait()
        if let failure { throw failure }
        answers[memberID] = accept
        requests.removeAll { $0.id == memberID }
    }

    public func removeFollower(_ memberID: UUID) async throws {
        await gate?.wait()
        if let failure { throw failure }
        follows.removeAll { $0.followerID == memberID }
    }

    public func fetchList(of memberID: UUID, followers: Bool) async throws -> [Member] {
        if let failure { throw failure }
        return lists[memberID] ?? []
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
    /// People found only by searching for them.
    public var strangers: [Member] = []
    public var cards: [String: MemberCard] = [:]
    public var failure: (any Error)?
    /// Holds a search until it's opened.
    public var gate: AsyncGate?
    public private(set) var queries: [String] = []

    public init(members: [Member] = []) {
        self.members = members
    }

    public func fetchAll() async throws -> [Member] {
        if let failure { throw failure }
        return members
    }

    public func find(_ query: String) async throws -> [Member] {
        queries.append(query)
        await gate?.wait()
        if let failure { throw failure }
        return strangers.filter { $0.username.hasPrefix(query) }
    }

    public func fetchCard(username: String) async throws -> MemberCard? {
        if let failure { throw failure }
        return cards[username]
    }
}

public final class FakePopularShowsBackend: PopularShowsBackend, @unchecked Sendable {
    public var shows: [PopularShow]
    public var failure: (any Error)?

    public init(shows: [PopularShow] = []) {
        self.shows = shows
    }

    public func fetchPopular() async throws -> [PopularShow] {
        if let failure { throw failure }
        return shows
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

public final class FakePrivacyBackend: PrivacyBackend, @unchecked Sendable {
    public var privacy = MemberPrivacy()
    public var failure: (any Error)?
    public private(set) var saved: [MemberPrivacy] = []

    public init() {}

    public func fetch(userID: UUID) async throws -> MemberPrivacy {
        if let failure { throw failure }
        return privacy
    }

    public func save(_ privacy: MemberPrivacy, userID: UUID) async throws {
        if let failure { throw failure }
        saved.append(privacy)
        self.privacy = privacy
    }
}
