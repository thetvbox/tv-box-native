import Foundation
import Observation
import TVBoxData

/// The feed of finishes, ratings, follows, and what friends are watching, for the people followed, narrowed by filters.
@MainActor
@Observable
public final class ActivityModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var scope: ActivityScope = .following
    public private(set) var selectedPeople: Set<UUID> = []
    public private(set) var selectedGenres: Set<Int> = []
    /// When the member last looked before this visit; items newer than this are marked new.
    private var previousVisit: Date?
    private var snapshot = ActivitySnapshot() {
        didSet {
            snapshotVersion += 1
            membersByID = Dictionary(snapshot.members.map { ($0.id, $0) }) { first, _ in first }
        }
    }
    private var genresByShow: [Int: [TmdbGenre]] = [:] {
        didSet { genresVersion += 1 }
    }
    private var snapshotVersion = 0
    private var genresVersion = 0
    private var membersByID: [UUID: Member] = [:]
    private var lastSeen: Date?
    private var scopeChosen = false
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
        await refresh()
    }

    /// Reads who's followed, then what they did; only the newest read lands.
    public func refresh() async {
        generation += 1
        let current = generation
        let services = services
        await follows.load()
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
            chooseScopeOnce()
            prune()
            await loadGenres()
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

    /// Learns the genres of the shows friends are watching, for the genre filter.
    private func loadGenres() async {
        let ids = Set(snapshot.watching.map(\.activity.showID)).filter { genresByShow[$0] == nil }
        guard !ids.isEmpty else { return }
        let details = await services.catalog.showDetails(ids: ids.sorted())
        genresByShow.merge(details.mapValues(\.genres)) { _, new in new }
        prune()
    }

    /// Opens on Trending the first time the member follows nobody, and never overrides a choice they made.
    private func chooseScopeOnce() {
        guard !scopeChosen, follows.phase == .loaded else { return }
        scopeChosen = true
        if follows.following.isEmpty { scope = .trending }
    }

    public func choose(_ scope: ActivityScope) {
        scopeChosen = true
        self.scope = scope
    }

    public func toggle(person id: UUID) {
        if selectedPeople.remove(id) == nil { selectedPeople.insert(id) }
        prune()
    }

    public func toggle(genre id: Int) {
        if selectedGenres.remove(id) == nil { selectedGenres.insert(id) }
    }

    public func clearFilters() {
        selectedPeople = []
        selectedGenres = []
    }

    public var isFiltering: Bool {
        !feed.pickedPeople.isEmpty || !feed.pickedGenres.isEmpty
    }

    /// Drops picked people and genres that are no longer here.
    private func prune() {
        selectedPeople = feed.pickedPeople
        selectedGenres = feed.pickedGenres
    }

    /// The feed for the current choices, worked out again only when one of them changed.
    private var feed: ActivityFeed {
        let inputs = ActivityFeed.Inputs(
            snapshotVersion: snapshotVersion,
            genresVersion: genresVersion,
            selectedPeople: selectedPeople,
            selectedGenres: selectedGenres,
            following: Set(follows.following.map(\.followedID))
        )
        if let cachedFeed, cachedFeed.inputs == inputs { return cachedFeed.feed }
        let feed = ActivityFeed(snapshot: snapshot, genresByShow: genresByShow, inputs: inputs, userID: userID, calendar: clock.calendar)
        cachedFeed = (inputs, feed)
        return feed
    }

    /// The feed for the picked people, grouped by day.
    public var days: [ActivityDay] { feed.days }

    /// Everything in the feed in order, for animating it as things arrive and go.
    public var itemIDs: [ActivityFeedItem.ID] { feed.itemIDs }

    /// What the picked friends are watching, in the picked genres.
    public var watching: [FriendWatchingEntry] { feed.watching }

    /// Everyone followed with something here, the busiest first, each with how much is theirs.
    public var people: [ActivityPerson] { feed.people }

    /// The genres of what the picked friends are watching, the most watched first, each with how many shows have it.
    public var genres: [ActivityGenre] { feed.genres }

    /// True when nothing has happened yet, as opposed to the filters hiding it.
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
