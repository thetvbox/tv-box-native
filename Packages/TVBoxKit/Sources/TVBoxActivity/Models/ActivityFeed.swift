import Foundation
import TVBoxData

/// Whose activity is shown, what kind of it, and which genre of what's being watched; nil means any.
nonisolated struct ActivityChoice: Equatable {
    var person: UUID?
    var kind = ActivityKind.everything
    var genre: Int?
}

/// What Activity shows for one set of choices, worked out once and reused until something it depends on changes.
nonisolated struct ActivityFeed {
    /// Everything the feed depends on; a change to any of them works the feed out again.
    struct Inputs: Equatable {
        let snapshotVersion: Int
        let genresVersion: Int
        let choice: ActivityChoice
        let following: Set<UUID>

        static func == (lhs: Inputs, rhs: Inputs) -> Bool {
            lhs.snapshotVersion == rhs.snapshotVersion && lhs.genresVersion == rhs.genresVersion
                && lhs.choice == rhs.choice && lhs.following == rhs.following
        }
    }

    let scopedFeed: [ActivityFeedItem]
    let days: [ActivityDay]
    /// Every item shown, in order.
    let itemIDs: [ActivityFeedItem.ID]
    /// The shelf over the feed.
    let watching: [FriendWatchingEntry]
    /// The page of everything being watched, which genres narrow.
    let watchingPage: [FriendWatchingEntry]
    let people: [ActivityPerson]
    let kinds: [ActivityKind]
    let genres: [ActivityGenre]
    let isEmpty: Bool
    /// What's picked and still here; someone unfollowed drops out on their own.
    let choice: ActivityChoice

    init(snapshot: ActivitySnapshot, genresByShow: [Int: [TmdbGenre]], inputs: Inputs, userID: UUID, calendar: Calendar) {
        let inScope = inputs.following.contains
        // Someone a friend followed is named only when the member may look at them too.
        let isShown = Set(snapshot.members.filter(\.isOpen).map(\.id)).union(inputs.following).union([userID]).contains
        scopedFeed = GroupActivity.feed(
            showEvents: snapshot.events.filter { inScope($0.userID) },
            followEvents: snapshot.followEvents.filter { inScope($0.followerID) && isShown($0.followedID) }
        )
        let scopedWatching = snapshot.watching.filter { $0.userID != userID && inScope($0.userID) }
        isEmpty = scopedFeed.isEmpty && scopedWatching.isEmpty
        people = Self.people(feed: scopedFeed, watching: scopedWatching, members: snapshot.members)
        var choice = inputs.choice
        if !people.contains(where: { $0.id == choice.person }) { choice.person = nil }
        let isPicked = { [person = choice.person] (id: UUID) in person == nil || person == id }
        let pickedFeed = scopedFeed.filter { isPicked($0.actorID) }
        let pickedWatching = scopedWatching.filter { isPicked($0.userID) }
        kinds = Self.kinds(feed: pickedFeed, isWatching: !pickedWatching.isEmpty)
        if !kinds.contains(choice.kind) { choice.kind = .everything }
        genres = Self.genres(of: pickedWatching, genresByShow: genresByShow)
        if !genresByShow.isEmpty, !genres.contains(where: { $0.id == choice.genre }) { choice.genre = nil }
        self.choice = choice
        days = ActivityDay.group(pickedFeed.filter(choice.kind.includes), calendar: calendar)
        itemIDs = days.flatMap(\.items).map(\.id)
        watching = choice.kind.showsWatching ? pickedWatching : []
        watchingPage = pickedWatching.filter { entry in
            guard let genre = choice.genre else { return true }
            return genresByShow[entry.activity.showID]?.contains { $0.id == genre } == true
        }
    }

    /// Everything, then each kind the picked friends have some of, so none ever leads to an empty feed.
    private static func kinds(feed: [ActivityFeedItem], isWatching: Bool) -> [ActivityKind] {
        ActivityKind.allCases.filter { kind in
            switch kind {
            case .everything: true
            case .watching: isWatching
            case .finished, .rated, .followed: feed.contains(where: kind.includes)
            }
        }
    }

    /// Everyone followed with something here, the busiest first, each with how much is theirs.
    private static func people(feed: [ActivityFeedItem], watching: [FriendWatchingEntry], members: [Member]) -> [ActivityPerson] {
        var counts: [UUID: Int] = [:]
        for item in feed { counts[item.actorID, default: 0] += 1 }
        for entry in watching { counts[entry.userID, default: 0] += 1 }
        return members
            .compactMap { member in counts[member.id].map { ActivityPerson(member: member, count: $0) } }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.member.username < $1.member.username }
    }

    /// The genres of what the picked friends are watching, the most watched first, each with how many shows have it.
    private static func genres(of watching: [FriendWatchingEntry], genresByShow: [Int: [TmdbGenre]]) -> [ActivityGenre] {
        var counts: [TmdbGenre: Int] = [:]
        for entry in watching {
            for genre in genresByShow[entry.activity.showID] ?? [] { counts[genre, default: 0] += 1 }
        }
        return counts
            .map { ActivityGenre(genre: $0.key, count: $0.value) }
            .sorted { $0.count != $1.count ? $0.count > $1.count : $0.genre.name < $1.genre.name }
    }
}
