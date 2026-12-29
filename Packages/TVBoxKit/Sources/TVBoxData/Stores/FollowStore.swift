import Foundation
import Observation

/// Who a member follows and who follows them, with optimistic follows and unfollows that can be undone.
@MainActor
@Observable
public final class FollowStore: ReadingStore {
    public private(set) var following: [Follow] = []
    public internal(set) var followers: [Follow] = []
    /// The people asked who haven't let the member in; someone who said no looks the same as someone who hasn't answered.
    public internal(set) var asked: Set<UUID> = []
    /// The people waiting for the member's answer, newest first.
    public internal(set) var requests: [Member] = []
    public internal(set) var phase: LoadPhase = .idle
    public internal(set) var errorMessage: String?
    /// Why the last follow, unfollow, or undo didn't save; separate from read errors so it can be shown as an alert.
    public internal(set) var saveError: String?

    public let undo: UndoSlot

    let backend: any FollowsBackend
    let userID: UUID
    private let readsRequests: Bool
    var pendingFollows: Set<UUID> = []
    var pendingUnfollows: Set<UUID> = []
    @ObservationIgnored var changes = LocalChanges<UUID>()
    @ObservationIgnored private let reading = SharedRead()

    public init(backend: any FollowsBackend, userID: UUID, readsRequests: Bool = true, undo: UndoSlot = UndoSlot()) {
        self.backend = backend
        self.userID = userID
        self.readsRequests = readsRequests
        self.undo = undo
    }

    public func isFollowing(_ memberID: UUID) -> Bool {
        following.contains { $0.followedID == memberID }
    }

    /// Whether following someone is still on its way to the server, which won't show their activity until it lands.
    public func isSaving(_ memberID: UUID) -> Bool {
        pendingFollows.contains(memberID)
    }

    public func state(of memberID: UUID) -> FollowState {
        if isFollowing(memberID) { return .following }
        return asked.contains(memberID) ? .requested : .none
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

    /// Reads the lists again; Activity, Find People, and Profile share a read under way where that's new enough.
    public func load(_ reread: Reread = .always) async {
        await reading.run(reread) { [self] in
            await readLists()
            return phase == .loaded
        }
    }

    /// Reads nothing more for a member who has signed out.
    func close() {
        reading.close()
    }

    /// Reads the lists, keeping any change made here while the read ran.
    private func readLists() async {
        let before = changes
        await read {
            async let followingRows = backend.fetchFollowing(userID: userID)
            async let followerRows = backend.fetchFollowers(userID: userID)
            async let askedIDs = readsRequests ? backend.fetchAsked() : []
            async let requestRows = readsRequests ? backend.fetchRequests() : []
            let (readFollowing, readFollowers, readAsked, readRequests) = try await (followingRows, followerRows, askedIDs, requestRows)
            following = changes.merging(readFollowing, into: following, since: before, by: \.followedID)
            followers = changes.merging(readFollowers, into: followers, since: before, by: \.followerID)
            asked = Set(changes.merging(readAsked, into: Array(asked), since: before, by: \.self))
            requests = changes.merging(readRequests, into: requests, since: before, by: \.id)
        }
    }

    /// Follows someone open to anyone, or asks to, showing it at once and putting it back if the save fails.
    @discardableResult
    public func follow(_ memberID: UUID, isOpen: Bool, at date: Date) async -> Bool {
        guard memberID != userID, state(of: memberID) == .none, !pendingUnfollows.contains(memberID) else { return true }
        let draft = Follow.draft(follower: userID, followed: memberID, at: date)
        saveError = nil
        pendingFollows.insert(memberID)
        changes.begin(memberID)
        defer {
            pendingFollows.remove(memberID)
            changes.end(memberID)
        }
        show(isOpen ? .following : .requested, draft)
        do {
            show(try await backend.ask(toFollow: memberID), draft)
            return true
        } catch {
            show(.none, draft)
            saveError = DataError.message(for: error)
            return false
        }
    }

    /// Puts someone in the one place their state belongs.
    private func show(_ state: FollowState, _ draft: Follow) {
        following.removeAll { $0.followedID == draft.followedID }
        asked.remove(draft.followedID)
        switch state {
        case .none: break
        case .requested: asked.insert(draft.followedID)
        case .following: following.insert(draft, at: 0)
        }
    }

    /// Unfollows a member at once; `undoMessage` offers to follow them again.
    @discardableResult
    public func unfollow(_ memberID: UUID, undoMessage: String? = nil) async -> Bool {
        guard !pendingFollows.contains(memberID),
              let index = following.firstIndex(where: { $0.followedID == memberID }) else { return true }
        let removed = following.remove(at: index)
        saveError = nil
        pendingUnfollows.insert(memberID)
        changes.begin(memberID)
        defer {
            pendingUnfollows.remove(memberID)
            changes.end(memberID)
        }
        do {
            try await backend.unfollow(followerID: userID, followedID: memberID)
            if let undoMessage {
                undo.offer(undoMessage, reverse: { [self] in
                    await follow(memberID, isOpen: true, at: removed.createdAt) ? nil : saveError
                })
            }
            return true
        } catch {
            if !isFollowing(memberID) { following.insert(removed, at: min(index, following.count)) }
            saveError = DataError.message(for: error)
            return false
        }
    }

    /// Unfollows with an undo for someone open to anyone; following anyone else again means asking, which no undo can promise.
    @discardableResult
    public func unfollow(_ member: Member) async -> Bool {
        guard member.isOpen else { return await unfollow(member.id) }
        return await unfollow(member.id, undoMessage: String(localized: "Unfollowed @\(member.username)", bundle: .module))
    }

    public func dismissSaveError() {
        saveError = nil
    }
}
