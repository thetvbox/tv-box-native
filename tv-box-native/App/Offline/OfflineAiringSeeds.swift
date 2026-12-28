import Foundation
import TVBoxData

/// The `-uitest-airing` shows: one waiting on a dated episode, one on an undated one, one announced with none, and one a season behind.
nonisolated enum OfflineAiringSeeds {
    private typealias Airing = OfflineConstants.Airing

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        [
            WatchRun(person: userID, show: Airing.lighthouseKeepers, name: "Lighthouse Keepers", total: Airing.lighthouseEpisodes,
                     watched: Airing.lighthouseWatched, hoursAgo: Airing.lighthouseHoursAgo),
            WatchRun(person: userID, show: Airing.saltMarsh, name: "Salt Marsh", total: Airing.saltMarshEpisodes,
                     watched: 1, hoursAgo: Airing.saltMarshHoursAgo),
            WatchRun(person: userID, show: Airing.secondFairway, name: "Second Fairway", total: Airing.secondFairwayEpisodes,
                     watched: 1, hoursAgo: Airing.secondFairwayHoursAgo)
        ].flatMap { $0.episodes(now: now) }
    }

    static func started(userID: UUID, now: Date) -> [ShowStarted] {
        let fields = OfflineRows.showRow(userID, show: Airing.longWinter, name: "The Long Winter", extra: [
            "started_at": OfflineRows.timestamp(hoursAgo: Airing.longWinterHoursAgo, now: now), "show_total_episodes": 0
        ])
        return OfflineRows.decode(ShowStarted.self, fields).map { [$0] } ?? []
    }
}
