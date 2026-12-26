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
        let run = WatchRun(
            person: userID, show: Show.andor, name: "Andor", total: Recap.andorDaysAgo.count, minutes: Recap.andorRuntimeMinutes
        )
        return Recap.andorDaysAgo.enumerated().compactMap { index, daysAgo in
            run.episode(index + 1, at: OfflineRows.timestamp(daysAgo: daysAgo, now: now))
        }
    }

    /// One-episode specials finished in the last hours, each its own show.
    private static func specials(userID: UUID, now: Date) -> [EpisodeWatched] {
        (1...Recap.specials).flatMap { number in
            WatchRun(
                person: userID, show: Recap.firstSpecialID + number, name: "Special \(number)", total: 1, hoursAgo: Double(number),
                minutes: Recap.specialRuntimeMinutes
            )
            .episodes(now: now)
        }
    }

    static func rewatches(userID: UUID, now: Date) -> [ShowRewatch] {
        let fields = OfflineRows.showRow(userID, show: Show.andor, name: "Andor", extra: [
            "rewatched_at": OfflineRows.timestamp(daysAgo: Recap.rewatchDaysAgo, now: now)
        ])
        return OfflineRows.decode(ShowRewatch.self, fields).map { [$0] } ?? []
    }
}
