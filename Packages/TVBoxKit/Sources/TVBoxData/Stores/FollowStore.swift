import Foundation
import Observation

/// Who a member follows and who follows them, with optimistic follows and unfollows that can be undone.
@MainActor
@Observable
public final class FollowStore: ReadingStore {
    public private(set) var following: [Follow] = []
    public private(set) var followers: [Follow] = []
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?
    /// Why the last follow, unfollow, or undo didn't save; separate from read errors so it can be shown as an alert.
    public private(set) var saveError: String?

    public let undo: UndoSlot

    private let backend: any FollowsBackend
    private let userID: UUID
    private var pendingFollows: [UUID: Follow] = [:]
    private var pendingUnfollows: Set<UUID> = []

    public init(backend: any FollowsBackend, userID: UUID, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.undo = undo
    }

    public func isFollowing(_ memberID: UUID) -> Bool {
        following.contains { $0.followedID == memberID }
    }

    public func followsYou(_ memberID: UUID) -> Bool {
        followers.contains { $0.followerID == memberID }
    }

    /// Shows follows kept from last time before anything is read; the next read replaces them.
    func restore(following kept: [Follow], followers keptFollowers: [Follow]) {
        guard phase == .idle else { return }
        following = kept
        followers = keptFollowers
        phase = .loaded
    }

    /// Reads both lists, keeping any follow or unfollow still on its way to the server.
    public func load() async {
        await read {
            async let followingRows = backend.fetchFollowing(userID: userID)
            async let followerRows = backend.fetchFollowers(userID: userID)
            let (readFollowing, readFollowers) = try await (followingRows, followerRows)
            following = withPendingChanges(readFollowing)
            followers = readFollowers
        }
    }

    /// Follows a member at once, putting it back if the save fails.
    @discardableResult
    public func follow(_ memberID: UUID, at date: Date) async -> Bool {
        guard memberID != userID, !isFollowing(memberID), !pendingUnfollows.contains(memberID) else { return true }
        let draft = Follow.draft(follower: userID, followed: memberID, at: date)
        saveError = nil
        pendingFollows[memberID] = draft
        defer { pendingFollows[memberID] = nil }
        following.insert(draft, at: 0)
        do {
            let stored = try await backend.follow(draft)
            following.removeAll { $0.followedID == memberID }
            following.insert(stored, at: 0)
            return true
        } catch {
            following.removeAll { $0.id == draft.id }
            saveError = DataError.message(for: error)
            return false
        }
    }

    /// Unfollows a member at once; `undoMessage` offers to follow them again.
    @discardableResult
    public func unfollow(_ memberID: UUID, undoMessage: String? = nil) async -> Bool {
        guard pendingFollows[memberID] == nil, let index = following.firstIndex(where: { $0.followedID == memberID }) else { return true }
        let removed = following.remove(at: index)
        saveError = nil
        pendingUnfollows.insert(memberID)
        defer { pendingUnfollows.remove(memberID) }
        do {
            try await backend.unfollow(followerID: userID, followedID: memberID)
            if let undoMessage {
                undo.offer(undoMessage, reverse: { [self] in
                    await follow(memberID, at: removed.createdAt) ? nil : saveError
                })
            }
            return true
        } catch {
            if !isFollowing(memberID) { following.insert(removed, at: min(index, following.count)) }
            saveError = DataError.message(for: error)
            return false
        }
    }

    /// Unfollows a member with an undo, the way every removal in the app works.
    @discardableResult
    public func unfollow(_ member: Member) async -> Bool {
        await unfollow(member.id, undoMessage: String(localized: "Unfollowed @\(member.username)", bundle: .module))
    }

    public func dismissSaveError() {
        saveError = nil
    }

    /// The rows just read, minus unfollows and plus follows the server hasn't confirmed yet.
    private func withPendingChanges(_ rows: [Follow]) -> [Follow] {
        let kept = rows.filter { !pendingUnfollows.contains($0.followedID) }
        let unconfirmed = pendingFollows.values.filter { draft in !kept.contains { $0.followedID == draft.followedID } }
        return unconfirmed + kept
    }
}
