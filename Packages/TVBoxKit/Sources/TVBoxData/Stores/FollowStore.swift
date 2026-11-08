import Foundation
import Observation

/// Who a member follows and who follows them, with optimistic follows and unfollows that can be undone.
@MainActor
@Observable
public final class FollowStore {
    public private(set) var following: [Follow] = []
    public private(set) var followers: [Follow] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    public let undo: UndoSlot

    private let backend: any FollowsBackend
    private let userID: UUID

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

    public func load() async {
        phase = .loading
        errorMessage = nil
        do {
            async let followingRows = backend.fetchFollowing(userID: userID)
            async let followerRows = backend.fetchFollowers(userID: userID)
            (following, followers) = try await (followingRows, followerRows)
            phase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }

    /// Follows a member at once, putting it back if the save fails.
    @discardableResult
    public func follow(_ memberID: UUID, at date: Date) async -> Bool {
        guard memberID != userID, !isFollowing(memberID) else { return true }
        let draft = Follow.draft(follower: userID, followed: memberID, at: date)
        errorMessage = nil
        following.insert(draft, at: 0)
        do {
            let stored = try await backend.follow(draft)
            following = following.map { $0.id == draft.id ? stored : $0 }
            return true
        } catch {
            following.removeAll { $0.id == draft.id }
            errorMessage = DataError.message(for: error)
            return false
        }
    }

    /// Unfollows a member at once; `undoMessage` offers to follow them again.
    @discardableResult
    public func unfollow(_ memberID: UUID, undoMessage: String? = nil) async -> Bool {
        guard let index = following.firstIndex(where: { $0.followedID == memberID }) else { return true }
        let removed = following.remove(at: index)
        errorMessage = nil
        do {
            try await backend.unfollow(followerID: userID, followedID: memberID)
            if let undoMessage {
                undo.offer(undoMessage) { [weak self] in await self?.follow(memberID, at: removed.createdAt) }
            }
            return true
        } catch {
            following.insert(removed, at: min(index, following.count))
            errorMessage = DataError.message(for: error)
            return false
        }
    }
}
