import Foundation
import TVBoxData

/// The `-uitest-heavy` library: Ada with two hundred finished shows, ten thousand episodes, for timing how fast a big
/// profile opens and scrolls.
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

    static func ratings(now: Date) -> [ShowRating] {
        (0..<Heavy.ratedShows).compactMap { show in
            OfflineRows.decode(ShowRating.self, OfflineRows.showRow(Person.ada, show: Heavy.firstShowID + show, name: name(show), extra: [
                "rating": Heavy.rating, "rated_at": OfflineRows.timestamp(hoursAgo: Double(show), now: now)
            ]))
        }
    }

    private static func name(_ show: Int) -> String {
        "Long Show \(show + 1)"
    }
}
