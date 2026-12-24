import Foundation
import TVBoxData

/// The `-uitest-heavy` library: Ada with 200 finished shows and 10,000 episodes, for timing how fast a big profile opens.
nonisolated enum OfflineHeavySeeds {
    private typealias Heavy = OfflineConstants.Heavy
    private typealias Person = OfflineConstants.People

    static func watched(_ userID: UUID = Person.ada, now: Date) -> [EpisodeWatched] {
        (0..<Heavy.shows).flatMap { show in
            (1...Heavy.episodesPerShow).compactMap { episode in
                let index = show * Heavy.episodesPerShow + episode
                let watchedAt = OfflineRows.timestamp(hoursAgo: Double(index), now: now)
                let row = OfflineRows.showRow(userID, show: Heavy.firstShowID + show, name: name(show), extra: [
                    "show_total_episodes": Heavy.episodesPerShow, "season_number": 1, "episode_number": episode,
                    "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": !index.isMultiple(of: Heavy.datedEvery),
                    "runtime_minutes": Heavy.runtimeMinutes, "created_at": watchedAt
                ])
                return OfflineRows.decode(EpisodeWatched.self, row)
            }
        }
    }

    /// Most of her finished shows, rated an hour apart, then a few new ones rated minutes ago without being watched.
    static func ratings(_ userID: UUID = Person.ada, now: Date) -> [ShowRating] {
        let finished = (0..<Heavy.ratedShows).map { (show: $0, name: name($0), hoursAgo: Double($0)) }
        let fresh = (0..<Heavy.freshRatings).map { index in
            (show: Heavy.shows + index, name: "New Show \(index + 1)", hoursAgo: Double(index) * Heavy.freshHoursApart)
        }
        return (fresh + finished).compactMap { show, name, hoursAgo in
            OfflineRows.decode(ShowRating.self, OfflineRows.showRow(userID, show: Heavy.firstShowID + show, name: name, extra: [
                "rating": Heavy.rating, "rated_at": OfflineRows.timestamp(hoursAgo: hoursAgo, now: now)
            ]))
        }
    }

    /// The shows the signed-in member is partway through, a few episodes into each.
    static func inProgress(_ userID: UUID, now: Date) -> [EpisodeWatched] {
        (0..<Heavy.inProgressShows).flatMap { show in
            (1...Heavy.watchedOfEach).compactMap { episode in
                let watchedAt = OfflineRows.timestamp(hoursAgo: Double(show * Heavy.watchedOfEach + episode), now: now)
                let row = OfflineRows.showRow(userID, show: Heavy.firstInProgressID + show, name: "Running Show \(show + 1)", extra: [
                    "show_total_episodes": Heavy.episodesPerShow, "season_number": 1, "episode_number": episode,
                    "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": false,
                    "runtime_minutes": Heavy.runtimeMinutes, "created_at": watchedAt
                ])
                return OfflineRows.decode(EpisodeWatched.self, row)
            }
        }
    }

    /// The catalog with a copy of one show, its seasons, and its services for each show partway through.
    static func catalog(_ data: Data) -> Data {
        guard ProcessInfo.processInfo.arguments.contains(Heavy.mineArgument),
              var root = (try? JSONSerialization.jsonObject(with: data)) as? [String: Any] else { return data }
        for section in ["shows", "seasons", "providers"] {
            guard var entries = root[section] as? [String: Any], var entry = entries[Heavy.modelShow] as? [String: Any] else { continue }
            for show in 0..<Heavy.inProgressShows {
                let id = Heavy.firstInProgressID + show
                if section != "seasons" { entry["id"] = id }
                if section == "shows" { entry["name"] = "Running Show \(show + 1)" }
                entries[String(id)] = entry
            }
            root[section] = entries
        }
        return (try? JSONSerialization.data(withJSONObject: root)) ?? data
    }

    private static func name(_ show: Int) -> String {
        "Long Show \(show + 1)"
    }
}
