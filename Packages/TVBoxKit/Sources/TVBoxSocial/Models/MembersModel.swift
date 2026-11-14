import Foundation
import Observation
import TVBoxData

/// Members whose usernames start with the same letter.
public nonisolated struct MemberSection: Identifiable, Equatable, Sendable {
    public let letter: String
    public let members: [Member]

    public var id: String { letter }
}

/// The group's members, who the signed-in member follows, and who follows them, with follows that can be undone.
@MainActor
@Observable
public final class MembersModel {
    public private(set) var members: [Member] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var saveError: String?

    @ObservationIgnored private let backend: any MembersBackend
    @ObservationIgnored private let follows: FollowStore
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(backend: any MembersBackend, follows: FollowStore, userID: UUID, now: @escaping @Sendable () -> Date = { .now }) {
        self.backend = backend
        self.follows = follows
        self.userID = userID
        self.now = now
    }

    /// Loads the directory and the member's follows the first time, or again after a failure.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        await refresh()
    }

    /// Reads the directory and follows again; pull to refresh lands here.
    public func refresh() async {
        loadError = nil
        let backend = backend
        async let directory = backend.fetchAll()
        await follows.load()
        do {
            members = try await directory
            phase = .loaded
        } catch {
            loadError = DataError.message(for: error)
            if phase != .loaded { phase = .failed }
        }
        if let message = follows.errorMessage, loadError == nil { loadError = message }
    }

    public func isMe(_ member: Member) -> Bool {
        member.id == userID
    }

    public func isFollowing(_ member: Member) -> Bool {
        follows.isFollowing(member.id)
    }

    public func followsYou(_ member: Member) -> Bool {
        follows.followsYou(member.id)
    }

    /// Members whose username or name contains the search, grouped by first letter, the member first in their own letter.
    public func sections(matching query: String) -> [MemberSection] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let matching = members.filter { member in
            trimmed.isEmpty || [member.username, member.nameForDisplay].contains { $0.localizedStandardContains(trimmed) }
        }
        let grouped = Dictionary(grouping: matching) { Self.letter(for: $0) }
        return grouped.keys.sorted(by: Self.sectionOrder).map { letter in
            MemberSection(letter: letter, members: (grouped[letter] ?? []).sorted {
                $0.username.localizedStandardCompare($1.username) == .orderedAscending
            })
        }
    }

    /// The people the member follows, most recently followed first.
    public var following: [Member] {
        people(follows.following.map(\.followedID))
    }

    /// The people following the member, most recently followed first.
    public var followers: [Member] {
        people(follows.followers.map(\.followerID))
    }

    /// The members with these ids, in the same order, skipping anyone no longer in the group.
    public func people(_ ids: [UUID]) -> [Member] {
        let byID = Dictionary(members.map { ($0.id, $0) }) { first, _ in first }
        return ids.compactMap { byID[$0] }
    }

    /// The member with this id, once the directory has loaded.
    public func member(_ id: UUID) -> Member? {
        members.first { $0.id == id }
    }

    public func follow(_ member: Member) async {
        guard await follows.follow(member.id, at: now()) else {
            saveError = follows.errorMessage
            return
        }
    }

    /// Unfollows with an undo, the way every removal in the app works.
    public func unfollow(_ member: Member) async {
        let message = String(localized: "Unfollowed @\(member.username)", bundle: .module)
        guard await follows.unfollow(member.id, undoMessage: message) else {
            saveError = follows.errorMessage
            return
        }
    }

    public func dismissSaveError() {
        saveError = nil
    }

    private static func letter(for member: Member) -> String {
        guard let first = member.username.first, first.isLetter else { return SocialConstants.otherSection }
        return String(first).uppercased()
    }

    private static func sectionOrder(_ lhs: String, _ rhs: String) -> Bool {
        if lhs == SocialConstants.otherSection { return false }
        if rhs == SocialConstants.otherSection { return true }
        return lhs.localizedStandardCompare(rhs) == .orderedAscending
    }
}
