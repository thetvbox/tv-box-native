import Foundation
import TVBoxData

/// The `-uitest-recap` history: Andor over two months, its rewatch a year back, and specials past the poster wall.
nonisolated enum OfflineRecapSeeds {
    private typealias Recap = OfflineConstants.Recap
    private typealias Show = OfflineConstants.Watching

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        andor(userID: userID, now: now) + specials(userID: userID, now: now)
    }

    private static func andor(userID: UUID, now: Date) -> [EpisodeWatched] {
        Recap.andorDaysAgo.enumerated().compactMap { index, daysAgo in
            let watchedAt = OfflineRows.timestamp(daysAgo: daysAgo, now: now)
            return OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(userID, show: Show.andor, name: "Andor", extra: [
                "show_total_episodes": Recap.andorDaysAgo.count, "season_number": 1, "episode_number": index + 1,
                "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": false,
                "runtime_minutes": Recap.andorRuntimeMinutes, "created_at": watchedAt
            ]))
        }
    }

    /// One-episode specials finished in the last hours, each its own show.
    private static func specials(userID: UUID, now: Date) -> [EpisodeWatched] {
        (1...Recap.specials).compactMap { number in
            let watchedAt = OfflineRows.timestamp(hoursAgo: Double(number), now: now)
            let row = OfflineRows.showRow(userID, show: Recap.firstSpecialID + number, name: "Special \(number)", extra: [
                "show_total_episodes": 1, "season_number": 1, "episode_number": 1, "episode_name": NSNull(), "watched_at": watchedAt,
                "watched_at_unknown": false, "runtime_minutes": Recap.specialRuntimeMinutes, "created_at": watchedAt
            ])
            return OfflineRows.decode(EpisodeWatched.self, row)
        }
    }

    static func rewatches(userID: UUID, now: Date) -> [ShowRewatch] {
        let fields = OfflineRows.showRow(userID, show: Show.andor, name: "Andor", extra: [
            "rewatched_at": OfflineRows.timestamp(daysAgo: Recap.rewatchDaysAgo, now: now)
        ])
        return OfflineRows.decode(ShowRewatch.self, fields).map { [$0] } ?? []
    }
}
