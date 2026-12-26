import Foundation
import TVBoxData

/// Someone's episodes of one season of a show, all watched at the same hour unless each is given its own, for seeding offline data.
nonisolated struct WatchRun {
    let person: UUID
    let show: Int
    let name: String
    let total: Int
    var season = 1
    var watched = 1
    var hoursAgo = 0.0
    var minutes: Int?
    var isUndated = false
    var episodeNames: [String] = []

    /// The first episodes, as many as were watched.
    func episodes(now: Date) -> [EpisodeWatched] {
        let watchedAt = OfflineRows.timestamp(hoursAgo: hoursAgo, now: now)
        return (1...watched).compactMap { episode($0, at: watchedAt) }
    }

    /// One episode watched at a time of its own.
    func episode(_ number: Int, at watchedAt: String) -> EpisodeWatched? {
        OfflineRows.decode(EpisodeWatched.self, OfflineRows.showRow(person, show: show, name: name, extra: [
            "show_total_episodes": total, "season_number": season, "episode_number": number,
            "episode_name": episodeNames.indices.contains(number - 1) ? episodeNames[number - 1] as Any : NSNull(),
            "watched_at": watchedAt, "watched_at_unknown": isUndated, "created_at": watchedAt,
            "runtime_minutes": minutes as Any? ?? NSNull()
        ]))
    }
}
