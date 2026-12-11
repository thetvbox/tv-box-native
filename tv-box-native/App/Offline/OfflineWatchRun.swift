import Foundation
import TVBoxData

/// Someone's first episodes of a show's first season, all watched at the same hour, for seeding offline data.
nonisolated struct WatchRun {
    let person: UUID
    let show: Int
    let name: String
    let total: Int
    let watched: Int
    let hoursAgo: Double
    var episodeNames: [String] = []

    func episodes(now: Date) -> [EpisodeWatched] {
        let watchedAt = OfflineRows.timestamp(hoursAgo: hoursAgo, now: now)
        return (1...watched).compactMap { number in
            OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(person, show: show, name: name, extra: [
                "show_total_episodes": total, "season_number": 1, "episode_number": number,
                "episode_name": episodeNames.indices.contains(number - 1) ? episodeNames[number - 1] as Any : NSNull(),
                "watched_at": watchedAt, "watched_at_unknown": false, "runtime_minutes": NSNull(), "created_at": watchedAt
            ]))
        }
    }
}
