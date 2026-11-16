import Foundation
import TVBoxData

/// The `-uitest-airing` shows: two episodes of Lighthouse Keepers watched before its third has a date, and The Long Winter started.
nonisolated enum OfflineAiringSeeds {
    private typealias Airing = OfflineConstants.Airing

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        (1...Airing.lighthouseWatched).compactMap { number in
            let watchedAt = OfflineRows.timestamp(hoursAgo: Airing.lighthouseHoursAgo, now: now)
            return OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(
                userID, show: Airing.lighthouseKeepers, name: "Lighthouse Keepers", extra: [
                    "show_total_episodes": Airing.lighthouseEpisodes, "season_number": 1, "episode_number": number,
                    "episode_name": NSNull(), "watched_at": watchedAt, "watched_at_unknown": false, "runtime_minutes": NSNull(),
                    "created_at": watchedAt
                ]
            ))
        }
    }

    static func started(userID: UUID, now: Date) -> [ShowStarted] {
        let fields = OfflineRows.showRow(userID, show: Airing.longWinter, name: "The Long Winter", extra: [
            "started_at": OfflineRows.timestamp(hoursAgo: Airing.longWinterHoursAgo, now: now), "show_total_episodes": 0
        ])
        return OfflineRows.decode(ShowStarted.self, fields).map { [$0] } ?? []
    }
}
