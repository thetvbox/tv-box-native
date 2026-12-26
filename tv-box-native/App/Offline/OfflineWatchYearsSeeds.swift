import Foundation
import TVBoxData

/// The `-uitest-watch-years` history: two episodes over a year ago and sixty logged without a date, for Watch Time's periods and days.
nonisolated enum OfflineWatchYearsSeeds {
    private typealias Years = OfflineConstants.WatchYears

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        let earlier = WatchRun(
            person: userID, show: Years.earlierShow, name: "Earlier Show", total: Years.earlierEpisodes, watched: Years.earlierEpisodes,
            hoursAgo: Double(Years.earlierDaysAgo) * OfflineConstants.hoursPerDay, minutes: Years.earlierRuntimeMinutes
        )
        let undated = WatchRun(
            person: userID, show: Years.undatedShow, name: "Undated Show", total: Years.undatedEpisodes, watched: Years.undatedEpisodes,
            minutes: Years.undatedRuntimeMinutes, isUndated: true
        )
        return [earlier, undated].flatMap { $0.episodes(now: now) }
    }
}
