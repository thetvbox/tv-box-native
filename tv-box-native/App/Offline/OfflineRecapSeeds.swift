import Foundation
import TVBoxData

/// The history `-uitest-recap` adds: Andor watched over two months and finished, and a rewatch of it more than a year ago.
nonisolated enum OfflineRecapSeeds {
    private typealias Recap = OfflineConstants.Recap
    private typealias Show = OfflineConstants.Watching

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        Recap.andorDaysAgo.enumerated().compactMap { index, daysAgo in
            let watchedAt = OfflineRows.timestamp(daysAgo: daysAgo, now: now)
            return OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(userID, show: Show.andor, name: "Andor", extra: [
                "show_total_episodes": Recap.andorDaysAgo.count, "season_number": 1, "episode_number": index + 1,
                "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": false,
                "runtime_minutes": Recap.andorRuntimeMinutes, "created_at": watchedAt
            ]))
        }
    }

    static func rewatches(userID: UUID, now: Date) -> [ShowRewatch] {
        let fields = OfflineRows.showRow(userID, show: Show.andor, name: "Andor", extra: [
            "rewatched_at": OfflineRows.timestamp(daysAgo: Recap.rewatchDaysAgo, now: now)
        ])
        return OfflineRows.decode(ShowRewatch.self, fields).map { [$0] } ?? []
    }
}
