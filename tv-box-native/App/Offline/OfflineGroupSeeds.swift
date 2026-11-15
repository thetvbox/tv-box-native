import Foundation
import TVBoxCore
import TVBoxData

/// The `watching` scenario's other members: Ada rewatched Andor and watches Shōgun; Grace watches The Bear and started Severance.
nonisolated enum OfflineGroupSeeds {
    private typealias Show = OfflineConstants.Watching
    private typealias Group = OfflineConstants.Group
    private typealias Person = OfflineConstants.People

    static func watched(now: Date) -> [EpisodeWatched] {
        [
            WatchRun(person: Person.ada, show: Show.andor, name: "Andor", total: Group.andorEpisodes,
                     watched: Group.andorEpisodes, hoursAgo: Group.andorFinishedHoursAgo),
            WatchRun(person: Person.ada, show: Show.shogun, name: "Shōgun", total: Show.shogunTotalEpisodes,
                     watched: Group.shogunEpisodesWatched, hoursAgo: Group.shogunHoursAgo),
            WatchRun(person: Person.grace, show: Show.bear, name: "The Bear", total: Show.bearTotalEpisodes,
                     watched: Group.bearEpisodesWatched, hoursAgo: Group.bearHoursAgo)
        ].flatMap { run in (1...run.watched).compactMap { episode(run, number: $0, now: now) } }
    }

    static func ratings(now: Date) -> [ShowRating] {
        [
            (Person.ada, Show.andor, "Andor", Group.andorRating, Group.andorFinishedHoursAgo),
            (Person.ada, Show.severance, "Severance", Group.severanceRating, Group.severanceRatedHoursAgo),
            (Person.grace, Show.slowHorses, "Slow Horses", Group.slowHorsesRating, Group.slowHorsesRatedHoursAgo)
        ].compactMap { person, show, name, rating, hoursAgo in
            OfflineRows.decode(ShowRating.self, OfflineRows.showRow(person, show: show, name: name, extra: [
                "rating": rating, "rated_at": OfflineRows.timestamp(hoursAgo: hoursAgo, now: now)
            ]))
        }
    }

    static func started(now: Date) -> [ShowStarted] {
        let fields = OfflineRows.showRow(Person.grace, show: Show.severance, name: "Severance", extra: [
            "started_at": OfflineRows.timestamp(hoursAgo: Group.severanceStartedHoursAgo, now: now),
            "show_total_episodes": Show.severanceTotalEpisodes
        ])
        return OfflineRows.decode(ShowStarted.self, fields).map { [$0] } ?? []
    }

    static func rewatches(now: Date) -> [ShowRewatch] {
        let fields = OfflineRows.showRow(Person.ada, show: Show.andor, name: "Andor", extra: [
            "rewatched_at": OfflineRows.timestamp(hoursAgo: Group.andorRewatchedHoursAgo, now: now)
        ])
        return OfflineRows.decode(ShowRewatch.self, fields).map { [$0] } ?? []
    }

    static func seasonRatings(now: Date) -> [SeasonRating] {
        let fields = OfflineRows.showRow(Person.ada, show: Show.severance, name: "Severance", extra: [
            "season_number": Show.severanceSecondSeason, "season_name": NSNull(), "rating": Group.severanceSeasonRating,
            "rated_at": OfflineRows.timestamp(hoursAgo: Group.severanceSeasonRatedHoursAgo, now: now)
        ])
        return OfflineRows.decode(SeasonRating.self, fields).map { [$0] } ?? []
    }

    /// Your Weekend Binges list of four shows, and Ada's Space and Spies list of two.
    static func lists(now: Date) -> (lists: [ShowList], items: [ShowListItem]) {
        let shelves = [
            SeededList(owner: AppUser.sample().id, name: "Weekend Binges", shows: [
                (Show.bear, "The Bear"), (Show.severance, "Severance"), (Show.slowHorses, "Slow Horses"), (Show.andor, "Andor")
            ]),
            SeededList(owner: Person.ada, name: "Space and Spies", shows: [(Show.andor, "Andor"), (Show.severance, "Severance")])
        ]
        let at = now.addingTimeInterval(-Group.listHoursAgo * OfflineConstants.secondsPerHour)
        var lists: [ShowList] = []
        var items: [ShowListItem] = []
        for shelf in shelves {
            guard let list = list(shelf.owner, name: shelf.name, now: now) else { continue }
            lists.append(list)
            items += shelf.shows.enumerated().map { index, show in
                let added = at.addingTimeInterval(-Double(index) * OfflineConstants.secondsPerMinute)
                return ShowListItem.draft(listID: list.id, show: ShowRef(id: show.0, name: show.1, posterPath: nil), at: added)
            }
        }
        return (lists, items)
    }

    private static func list(_ owner: UUID, name: String, now: Date) -> ShowList? {
        let at = OfflineRows.timestamp(hoursAgo: Group.listHoursAgo, now: now)
        return OfflineRows.decode(ShowList.self, [
            "id": UUID().uuidString, "user_id": owner.uuidString, "name": name, "description": NSNull(), "created_at": at, "updated_at": at
        ])
    }

    private static func episode(_ run: WatchRun, number: Int, now: Date) -> EpisodeWatched? {
        let watchedAt = OfflineRows.timestamp(hoursAgo: run.hoursAgo, now: now)
        return OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(run.person, show: run.show, name: run.name, extra: [
            "show_total_episodes": run.total, "season_number": 1, "episode_number": number, "episode_name": NSNull(),
            "watched_at": watchedAt, "watched_at_unknown": false, "runtime_minutes": NSNull(), "created_at": watchedAt
        ]))
    }
}

/// One member's seeded list and its shows, newest first.
private nonisolated struct SeededList {
    let owner: UUID
    let name: String
    let shows: [(Int, String)]
}

/// The first episodes of a show one member watched, all at the same time.
private nonisolated struct WatchRun {
    let person: UUID
    let show: Int
    let name: String
    let total: Int
    let watched: Int
    let hoursAgo: Double
}
