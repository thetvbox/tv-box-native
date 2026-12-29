import Foundation
import Observation
import TVBoxCore
import TVBoxData

/// The people the signed-in member knows, and where they stand with each: who they follow or asked to, who follows them, and who asked.
@MainActor
@Observable
public final class MembersModel {
    public private(set) var members: [Member] = []
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?

    /// The first read while it runs, which every screen that asks meanwhile waits for.
    @ObservationIgnored private var loading: Task<Void, Never>?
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
        if let loading { return await loading.value }
        guard phase.needsLoad else { return }
        phase = .loading
        let work = Task { await read(.unlessRecent) }
        loading = work
        await work.value
        loading = nil
    }

    /// Reads the directory and follows again; pull to refresh lands here.
    public func refresh() async {
        await read(.always)
    }

    private func read(_ reread: Reread) async {
        loadError = nil
        let backend = backend
        async let directory = backend.fetchAll()
        await follows.load(reread)
        do {
            members = try await directory
        } catch where DataError.isCancellation(error) {
            if phase == .loading { phase = .idle }
            return
        } catch {
            loadError = DataError.message(for: error)
            phase.fail()
            return
        }
        // Without follows every row would offer Follow, even to people already followed, so a first load fails instead.
        if let message = follows.errorMessage {
            loadError = message
            phase.fail()
            return
        }
        phase = .loaded
    }

    /// Whether the member may see what someone watches: their own, anyone's who's open to it, and anyone's who let them in.
    public func canSee(_ member: Member) -> Bool {
        isMe(member) || member.isOpen || state(of: member) == .following
    }

    /// Keeps someone met by searching, asking, or answering, so every page can name them.
    func remember(_ member: Member) {
        if self.member(member.id) == nil { members.append(member) }
    }

    /// Reads who follows whom again, as when a push says it changed.
    public func refreshFollows() async {
        await follows.load()
        for asker in follows.requests { remember(asker) }
    }

    public func isMe(_ member: Member) -> Bool {
        member.id == userID
    }

    public func state(of member: Member) -> FollowState {
        follows.state(of: member.id)
    }

    public func followsYou(_ member: Member) -> Bool {
        follows.followsYou(member.id)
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

    /// Why the last follow, unfollow, or undo didn't save, wherever in the app it was tapped.
    public var saveError: String? { follows.saveError }

    /// The people waiting for the member's answer, newest first.
    public var requests: [Member] { follows.requests }

    /// The people following the member they don't follow or haven't asked, most recent first.
    public var toFollowBack: [Member] {
        followers.filter { state(of: $0) == .none }
    }

    /// Follows someone open to anyone, and asks everyone else.
    public func follow(_ member: Member) async {
        remember(member)
        await follows.follow(member.id, isOpen: member.isOpen, at: now())
    }

    public func takeBackRequest(to member: Member) async {
        await follows.takeBackRequest(to: member.id)
    }

    /// Lets someone in or turns them down; false when that couldn't be saved.
    @discardableResult
    public func answerRequest(from member: Member, accept: Bool) async -> Bool {
        remember(member)
        return await follows.answerRequest(from: member, accept: accept, at: now())
    }

    /// Stops someone following the member; they aren't told.
    public func removeFollower(_ member: Member) async {
        await follows.removeFollower(member.id)
    }

    /// Unfollows, with an undo for someone who can be followed again without asking.
    public func unfollow(_ member: Member) async {
        await follows.unfollow(member)
    }

    public func dismissSaveError() {
        follows.dismissSaveError()
    }
}
