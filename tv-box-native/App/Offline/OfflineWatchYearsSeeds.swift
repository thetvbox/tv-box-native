import Foundation
import TVBoxData

/// The `-uitest-watch-years` history: two episodes over a year ago and sixty logged without a date, for Watch Time's periods and days.
nonisolated enum OfflineWatchYearsSeeds {
    private typealias Years = OfflineConstants.WatchYears

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        let earlier = SeededRun(
            show: Years.earlierShow, name: "Earlier Show", episodes: Years.earlierEpisodes,
            watchedAt: OfflineRows.timestamp(daysAgo: Years.earlierDaysAgo, now: now), unknown: false, minutes: Years.earlierRuntimeMinutes
        )
        let undated = SeededRun(
            show: Years.undatedShow, name: "Undated Show", episodes: Years.undatedEpisodes,
            watchedAt: OfflineRows.timestamp(now), unknown: true, minutes: Years.undatedRuntimeMinutes
        )
        return [earlier, undated].flatMap { $0.episodes(userID) }
    }
}

/// A run of one show's first episodes, all watched at the same time or all without a date.
private nonisolated struct SeededRun {
    let show: Int
    let name: String
    let episodes: Int
    let watchedAt: String
    let unknown: Bool
    let minutes: Int

    func episodes(_ userID: UUID) -> [EpisodeWatched] {
        (1...episodes).compactMap { number in
            OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(userID, show: show, name: name, extra: [
                "show_total_episodes": episodes, "season_number": 1, "episode_number": number, "episode_name": NSNull(),
                "watched_at": watchedAt, "watched_at_unknown": unknown, "runtime_minutes": minutes, "created_at": watchedAt
            ]))
        }
    }
}
