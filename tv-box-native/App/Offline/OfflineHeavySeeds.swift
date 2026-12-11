import Foundation
import TVBoxData

/// The `-uitest-heavy` library: Ada with 200 finished shows and 10,000 episodes, for timing how fast a big profile opens.
nonisolated enum OfflineHeavySeeds {
    private typealias Heavy = OfflineConstants.Heavy
    private typealias Person = OfflineConstants.People

    static func watched(now: Date) -> [EpisodeWatched] {
        (0..<Heavy.shows).flatMap { show in
            (1...Heavy.episodesPerShow).compactMap { episode in
                let index = show * Heavy.episodesPerShow + episode
                let watchedAt = OfflineRows.timestamp(hoursAgo: Double(index), now: now)
                let row = OfflineRows.showRow(Person.ada, show: Heavy.firstShowID + show, name: name(show), extra: [
                    "show_total_episodes": Heavy.episodesPerShow, "season_number": 1, "episode_number": episode,
                    "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": !index.isMultiple(of: Heavy.datedEvery),
                    "runtime_minutes": Heavy.runtimeMinutes, "created_at": watchedAt
                ])
                return OfflineRows.decode(EpisodeWatched.self, row)
            }
        }
    }

    /// Most of her finished shows, rated an hour apart, then a few new ones rated minutes ago without being watched.
    static func ratings(now: Date) -> [ShowRating] {
        let finished = (0..<Heavy.ratedShows).map { (show: $0, name: name($0), hoursAgo: Double($0)) }
        let fresh = (0..<Heavy.freshRatings).map { index in
            (show: Heavy.shows + index, name: "New Show \(index + 1)", hoursAgo: Double(index) * Heavy.freshHoursApart)
        }
        return (fresh + finished).compactMap { show, name, hoursAgo in
            OfflineRows.decode(ShowRating.self, OfflineRows.showRow(Person.ada, show: Heavy.firstShowID + show, name: name, extra: [
                "rating": Heavy.rating, "rated_at": OfflineRows.timestamp(hoursAgo: hoursAgo, now: now)
            ]))
        }
    }

    private static func name(_ show: Int) -> String {
        "Long Show \(show + 1)"
    }
}
