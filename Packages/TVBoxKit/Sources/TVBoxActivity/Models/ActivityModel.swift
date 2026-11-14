import Foundation
import Observation
import TVBoxData

/// The group feed of finishes, ratings, follows, and what friends are watching, for followed people or everyone, narrowed by filters.
@MainActor
@Observable
public final class ActivityModel {
    public private(set) var phase: LoadPhase = .idle
    public private(set) var loadError: String?
    public private(set) var saveError: String?
    public private(set) var scope: ActivityScope = .following
    public private(set) var selectedPeople: Set<UUID> = []
    public private(set) var selectedGenres: Set<Int> = []
    /// When the member last looked before this visit; items newer than this are marked new.
    private var previousVisit: Date?
    private(set) var snapshot = ActivitySnapshot()
    private var genresByShow: [Int: [TmdbGenre]] = [:]
    private var lastSeen: Date?
    private var scopeChosen = false
    private var generation = 0

    @ObservationIgnored private let services: ActivityServices
    @ObservationIgnored private let follows: FollowStore
    @ObservationIgnored private let seen: ActivitySeenStore
    @ObservationIgnored private let userID: UUID
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: @Sendable () -> Date

    public init(
        services: ActivityServices,
        follows: FollowStore,
        seen: ActivitySeenStore,
        userID: UUID,
        calendar: Calendar = .current,
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.services = services
        self.follows = follows
        self.seen = seen
        self.userID = userID
        self.calendar = calendar
        self.now = now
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

    /// Reads the whole group again; only the newest read lands.
    public func refresh() async {
        generation += 1
        let current = generation
        let services = services
        async let read = Self.read(services)
        await follows.load()
        let result = await read
        guard current == generation else { return }
        switch result {
        case .success(let snapshot):
            self.snapshot = snapshot
            loadError = follows.errorMessage
            phase = .loaded
            if lastSeen == nil { markSeen() }
            chooseScopeOnce()
            prune()
            await loadGenres()
        case .failure(let error):
            loadError = DataError.message(for: error)
            if phase != .loaded { phase = .failed }
        }
    }

    private nonisolated static func read(_ services: ActivityServices) async -> Result<ActivitySnapshot, any Error> {
        do {
            return .success(try await ActivitySnapshot.load(from: services))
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

    /// Shows the whole group the first time the member follows nobody, and never overrides a choice they made.
    private func chooseScopeOnce() {
        guard !scopeChosen, follows.phase == .loaded else { return }
        scopeChosen = true
        if follows.following.isEmpty { scope = .everyone }
    }

    public func choose(_ scope: ActivityScope) {
        scopeChosen = true
        self.scope = scope
        prune()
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
        !selectedPeople.isEmpty || !selectedGenres.isEmpty
    }

    /// Drops picked people and genres that the scope or the picked people no longer include.
    private func prune() {
        let people = Set(self.people.map(\.id))
        selectedPeople.formIntersection(people)
        guard !genresByShow.isEmpty else { return }
        selectedGenres.formIntersection(Set(genres.map(\.id)))
    }

    private func isInScope(_ memberID: UUID) -> Bool {
        switch scope {
        case .everyone: true
        case .following: follows.isFollowing(memberID)
        }
    }

    private func isPicked(_ memberID: UUID) -> Bool {
        selectedPeople.isEmpty || selectedPeople.contains(memberID)
    }

    /// Everything in scope, before the person filter, newest first.
    private var scopedFeed: [ActivityFeedItem] {
        GroupActivity.feed(
            showEvents: snapshot.events.filter { isInScope($0.userID) },
            followEvents: snapshot.followEvents.filter { isInScope($0.followerID) }
        )
    }

    /// What friends in scope are watching, before any filter; the member's own shows live on Home.
    private var scopedWatching: [FriendWatchingEntry] {
        snapshot.watching.filter { $0.userID != userID && isInScope($0.userID) }
    }

    /// The feed in scope and for the picked people, grouped by day.
    public var days: [ActivityDay] {
        ActivityDay.group(scopedFeed.filter { isPicked($0.actorID) }, calendar: calendar)
    }

    /// What the picked friends are watching, in the picked genres.
    public var watching: [FriendWatchingEntry] {
        scopedWatching.filter { entry in
            isPicked(entry.userID) && (selectedGenres.isEmpty || !selectedGenres.isDisjoint(with: genreIDs(of: entry)))
        }
    }

    /// Everyone with something in scope, the busiest first, each with how much is theirs.
    public var people: [ActivityPerson] {
        var counts: [UUID: Int] = [:]
        for item in scopedFeed { counts[item.actorID, default: 0] += 1 }
        for entry in scopedWatching { counts[entry.userID, default: 0] += 1 }
        return snapshot.members
            .compactMap { member in counts[member.id].map { ActivityPerson(member: member, count: $0) } }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.member.username < $1.member.username }
    }

    /// The genres of what the picked friends are watching, the most watched first, each with how many shows have it.
    public var genres: [ActivityGenre] {
        var counts: [TmdbGenre: Int] = [:]
        for entry in scopedWatching where isPicked(entry.userID) {
            for genre in genresByShow[entry.activity.showID] ?? [] { counts[genre, default: 0] += 1 }
        }
        return counts
            .map { ActivityGenre(genre: $0.key, count: $0.value) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.genre.name < $1.genre.name }
    }

    /// True when nothing in scope has happened yet, as opposed to the filters hiding it.
    public var isEmptyInScope: Bool {
        scopedFeed.isEmpty && scopedWatching.isEmpty
    }

    public var followsNobody: Bool {
        follows.following.isEmpty
    }

    private func genreIDs(of entry: FriendWatchingEntry) -> Set<Int> {
        Set((genresByShow[entry.activity.showID] ?? []).map(\.id))
    }

    /// How much other people did since the member last looked, for the tab's badge.
    public var newCount: Int {
        guard let lastSeen else { return 0 }
        return scopedFeed.count { $0.actorID != userID && $0.at > lastSeen }
    }

    /// True for something someone else did since the member's previous visit.
    public func isNew(_ item: ActivityFeedItem) -> Bool {
        guard let previousVisit else { return false }
        return item.actorID != userID && item.at > previousVisit
    }

    /// Starts a visit: what arrived since the last one is marked new, and the badge clears.
    public func beginVisit() {
        previousVisit = lastSeen
        markSeen()
    }

    /// Clears the badge, keeping this visit's new marks.
    public func markSeen() {
        let date = now()
        lastSeen = date
        seen.lastSeen = date
    }

    public func member(_ id: UUID) -> Member? {
        snapshot.members.first { $0.id == id }
    }

    public func isMe(_ id: UUID) -> Bool {
        id == userID
    }

    public func isFollowing(_ id: UUID) -> Bool {
        follows.isFollowing(id)
    }

    public func follow(_ member: Member) async {
        if !(await follows.follow(member.id, at: now())) { saveError = follows.errorMessage }
    }

    /// Unfollows with an undo, the way every removal in the app works.
    public func unfollow(_ member: Member) async {
        let message = String(localized: "Unfollowed @\(member.username)", bundle: .module)
        if !(await follows.unfollow(member.id, undoMessage: message)) { saveError = follows.errorMessage }
    }

    public func dismissSaveError() {
        saveError = nil
    }
}
