import Foundation
import TVBoxData

/// The `watching` scenario's library: The Bear part watched, Shōgun started, Severance awaiting its finale, Andor rated, Slow Horses saved.
nonisolated enum OfflineSeeds {
    private typealias Show = OfflineConstants.Watching

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        let bear = WatchRun(
            person: userID, show: Show.bear, name: "The Bear", total: Show.bearTotalEpisodes, watched: Show.bearEpisodesWatched,
            hoursAgo: Double(Show.bearDaysAgo) * OfflineConstants.hoursPerDay, minutes: Show.bearRuntimeMinutes
        )
        let severance = WatchRun(
            person: userID, show: Show.severance, name: "Severance", total: Show.severanceTotalEpisodes,
            watched: Show.severanceSeasonOneEpisodes, hoursAgo: Double(Show.severanceDaysAgo) * OfflineConstants.hoursPerDay,
            minutes: Show.severanceRuntimeMinutes
        )
        var secondSeason = severance
        secondSeason.season = Show.severanceSecondSeason
        secondSeason.watched = Show.severanceSeasonTwoAired
        return [bear, severance, secondSeason].flatMap { $0.episodes(now: now) }
    }

    static func started(userID: UUID, now: Date) -> [ShowStarted] {
        let fields = OfflineRows.showRow(userID, show: Show.shogun, name: "Shōgun", extra: [
            "started_at": OfflineRows.timestamp(daysAgo: Show.shogunDaysAgo, now: now), "show_total_episodes": Show.shogunTotalEpisodes
        ])
        return OfflineRows.decode(ShowStarted.self, fields).map { [$0] } ?? []
    }

    static func watchlist(userID: UUID, now: Date) -> [WatchlistItem] {
        [(Show.slowHorses, "Slow Horses")].compactMap { show, name in
            OfflineRows.decode(WatchlistItem.self, OfflineRows.showRow(userID, show: show, name: name, extra: [
                "added_at": OfflineRows.timestamp(daysAgo: Show.watchlistDaysAgo, now: now)
            ]))
        }
    }

    static func ratings(userID: UUID, now: Date) -> [ShowRating] {
        [(Show.severance, "Severance", Show.severanceRating), (Show.andor, "Andor", Show.andorRating)].compactMap { show, name, rating in
            OfflineRows.decode(ShowRating.self, OfflineRows.showRow(userID, show: show, name: name, extra: [
                "rating": rating, "rated_at": OfflineRows.timestamp(daysAgo: Show.severanceDaysAgo, now: now)
            ]))
        }
    }
}
