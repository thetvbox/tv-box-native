import Foundation
import TVBoxData

/// What Activity shows for one set of choices, worked out once and reused until something it depends on changes.
nonisolated struct ActivityFeed {
    /// Everything the feed depends on; a change to any of them works the feed out again.
    struct Inputs: Equatable {
        let snapshotVersion: Int
        let genresVersion: Int
        let selectedPeople: Set<UUID>
        let selectedGenres: Set<Int>
        let following: Set<UUID>

        static func == (lhs: Inputs, rhs: Inputs) -> Bool {
            lhs.snapshotVersion == rhs.snapshotVersion && lhs.genresVersion == rhs.genresVersion
                && lhs.selectedPeople == rhs.selectedPeople && lhs.selectedGenres == rhs.selectedGenres && lhs.following == rhs.following
        }
    }

    let scopedFeed: [ActivityFeedItem]
    let days: [ActivityDay]
    /// Every item shown, in order.
    let itemIDs: [ActivityFeedItem.ID]
    let watching: [FriendWatchingEntry]
    let people: [ActivityPerson]
    let genres: [ActivityGenre]
    let isEmpty: Bool
    /// The picked people and genres still in view; someone unfollowed drops out on their own.
    let pickedPeople: Set<UUID>
    let pickedGenres: Set<Int>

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
        let picked = inputs.selectedPeople.intersection(people.map(\.id))
        pickedPeople = picked
        let isPicked = { (id: UUID) in picked.isEmpty || picked.contains(id) }
        let pickedWatching = scopedWatching.filter { isPicked($0.userID) }
        genres = Self.genres(of: pickedWatching, genresByShow: genresByShow)
        let genreChoice = genresByShow.isEmpty ? inputs.selectedGenres : inputs.selectedGenres.intersection(genres.map(\.id))
        pickedGenres = genreChoice
        days = ActivityDay.group(scopedFeed.filter { isPicked($0.actorID) }, calendar: calendar)
        itemIDs = days.flatMap(\.items).map(\.id)
        watching = pickedWatching.filter { entry in
            genreChoice.isEmpty || !genreChoice.isDisjoint(with: (genresByShow[entry.activity.showID] ?? []).map(\.id))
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
