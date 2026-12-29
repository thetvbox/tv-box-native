import Foundation
import Observation
import TVBoxData

/// The feed of finishes, ratings, follows, and what friends are watching, for the people followed.
@MainActor
@Observable
public final class ActivityModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    private var pickedKind = ActivityKind.everything
    /// When the member last looked before this visit; items newer than this are marked new.
    private var previousVisit: Date?
    private var snapshot = ActivitySnapshot() {
        didSet {
            snapshotVersion += 1
            membersByID = Dictionary(snapshot.members.map { ($0.id, $0) }) { first, _ in first }
        }
    }
    private var snapshotVersion = 0
    private var membersByID: [UUID: Member] = [:]
    private var lastSeen: Date?
    /// Whose rows the snapshot holds.
    private var readPeople: Set<UUID> = []
    private var generation = 0

    @ObservationIgnored private let services: ActivityServices
    @ObservationIgnored private let follows: FollowStore
    @ObservationIgnored private let seen: ActivitySeenStore
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let clock: ActivityClock
    @ObservationIgnored private var settling: Task<Void, Never>?
    @ObservationIgnored private var cachedFeed: (inputs: ActivityFeed.Inputs, feed: ActivityFeed)?

    public init(
        services: ActivityServices,
        follows: FollowStore,
        seen: ActivitySeenStore,
        userID: UUID,
        clock: ActivityClock = ActivityClock()
    ) {
        self.services = services
        self.follows = follows
        self.seen = seen
        self.userID = userID
        self.clock = clock
        lastSeen = seen.lastSeen
    }

    /// The undo offer an unfollow made here leaves behind.
    public var undo: UndoSlot { follows.undo }

    /// Loads the feed the first time, or again after a failure.
    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        await read(.unlessRecent)
    }

    /// Reads who's followed, then what they did; only the newest read lands.
    public func refresh() async {
        await read(.always)
    }

    private func read(_ reread: Reread) async {
        generation += 1
        let current = generation
        let services = services
        await follows.load(reread)
        let following = follows.following.map(\.followedID)
        let result = await Self.read(services, following: following)
        guard current == generation else { return }
        switch result {
        case .success(let snapshot):
            self.snapshot = snapshot
            readPeople = Set(following)
            loadError = follows.errorMessage
            // Without follows the feed would claim the member follows nobody, so a first load fails instead.
            guard follows.phase != .failed || phase == .loaded else {
                phase = .failed
                return
            }
            phase = .loaded
            if lastSeen == nil { markSeen() }
        case .failure(let error) where DataError.isCancellation(error):
            if phase == .loading { phase = .idle }
        case .failure(let error):
            loadError = DataError.message(for: error)
            phase.fail()
        }
    }

    /// Reads the group again a moment after anyone changes something, for as long as the calling task runs.
    public func followChanges() async {
        for await _ in services.changes.changes() {
            settling?.cancel()
            settling = Task { [weak self, clock] in
                guard (try? await clock.sleep(ActivityConstants.changeSettle)) != nil else { return }
                await self?.refresh()
            }
        }
        settling?.cancel()
    }

    /// Reads the rows and builds the feed from them away from the main thread.
    @concurrent
    private nonisolated static func read(_ services: ActivityServices, following: [UUID]) async -> Result<ActivitySnapshot, any Error> {
        do {
            return .success(try await ActivitySnapshot.load(from: services, following: following))
        } catch {
            return .failure(error)
        }
    }

    /// What kind of activity is shown.
    public var kind: ActivityKind { feed.kind }

    public func choose(kind: ActivityKind) {
        pickedKind = kind
    }

    /// The feed as things stand, worked out again only when something it depends on changed.
    private var feed: ActivityFeed {
        let inputs = ActivityFeed.Inputs(
            snapshotVersion: snapshotVersion,
            kind: pickedKind,
            following: Set(follows.following.map(\.followedID))
        )
        if let cachedFeed, cachedFeed.inputs == inputs { return cachedFeed.feed }
        let feed = ActivityFeed(snapshot: snapshot, inputs: inputs, userID: userID, calendar: clock.calendar)
        cachedFeed = (inputs, feed)
        return feed
    }

    /// The feed, grouped by day and then by friend.
    public var days: [ActivityDay] { feed.days }

    /// Everything in the feed in order, for animating it as things arrive and go.
    public var itemIDs: [ActivityFeedItem.ID] { feed.itemIDs }

    /// What each friend is partway through, whoever watched something last first.
    public var watching: [FriendWatching] { feed.watching }

    /// The kinds of activity there's some of, everything first.
    public var kinds: [ActivityKind] { feed.kinds }

    /// True when nothing has happened yet, as opposed to the kind picked hiding it.
    public var isEmpty: Bool { feed.isEmpty }

    /// True once someone was followed after the feed was read, so what they did isn't here yet.
    public var isMissingSomeone: Bool {
        phase == .loaded && follows.following.contains { !readPeople.contains($0.followedID) && !follows.isSaving($0.followedID) }
    }

    public var followsNobody: Bool {
        follows.following.isEmpty
    }

    /// How much other people did since the member last looked, for the tab's badge.
    public var newCount: Int {
        guard let lastSeen else { return 0 }
        return feed.scopedFeed.count { $0.actorID != userID && $0.at > lastSeen }
    }

    /// True for something someone else did since the member's previous visit.
    public func isNew(_ item: ActivityFeedItem) -> Bool {
        guard let previousVisit else { return false }
        return item.actorID != userID && item.at > previousVisit
    }

    /// Starts a visit: what arrived since the last one is marked new, and the badge clears.
    public func beginVisit() {
        previousVisit = lastSeen ?? clock.now()
        markSeen()
    }

    /// Clears the badge, keeping this visit's new marks.
    public func markSeen() {
        let date = clock.now()
        lastSeen = date
        seen.lastSeen = date
    }

    public func member(_ id: UUID) -> Member? {
        membersByID[id]
    }

    public func isMe(_ id: UUID) -> Bool {
        id == userID
    }

    public func state(of id: UUID) -> FollowState {
        follows.state(of: id)
    }

    public func follow(_ member: Member) async {
        await follows.follow(member.id, isOpen: member.isOpen, at: clock.now())
    }

    /// Unfollows, with an undo for someone who can be followed again without asking.
    public func unfollow(_ member: Member) async {
        await follows.unfollow(member)
    }
}
