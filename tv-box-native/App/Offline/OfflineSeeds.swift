import Foundation
import TVBoxData

/// The `watching` scenario's library: The Bear part watched, Shōgun started, Severance awaiting its finale, Andor rated, Slow Horses saved.
nonisolated enum OfflineSeeds {
    private typealias Show = OfflineConstants.Watching

    static func watched(userID: UUID, now: Date) -> [EpisodeWatched] {
        let bear = SeededShow(id: Show.bear, name: "The Bear", total: Show.bearTotalEpisodes, daysAgo: Show.bearDaysAgo)
        let severance = SeededShow(
            id: Show.severance, name: "Severance", total: Show.severanceTotalEpisodes, daysAgo: Show.severanceDaysAgo
        )
        let bearKeys: [(SeededShow, EpisodeKey)] = (1...Show.bearEpisodesWatched).map { (bear, EpisodeKey(season: 1, episode: $0)) }
        let firstSeason: [(SeededShow, EpisodeKey)] = (1...Show.severanceSeasonOneEpisodes).map {
            (severance, EpisodeKey(season: 1, episode: $0))
        }
        let secondSeason: [(SeededShow, EpisodeKey)] = (1...Show.severanceSeasonTwoAired).map {
            (severance, EpisodeKey(season: Show.severanceSecondSeason, episode: $0))
        }
        return (bearKeys + firstSeason + secondSeason).compactMap { show, key in episode(userID, of: show, key, now: now) }
    }

    static func started(userID: UUID, now: Date) -> [ShowStarted] {
        let fields = row(userID, show: Show.shogun, name: "Shōgun", extra: [
            "started_at": timestamp(daysAgo: Show.shogunDaysAgo, now: now), "show_total_episodes": Show.shogunTotalEpisodes
        ])
        return OfflineRows.decode(ShowStarted.self, fields).map { [$0] } ?? []
    }

    static func watchlist(userID: UUID, now: Date) -> [WatchlistItem] {
        [(Show.slowHorses, "Slow Horses")].compactMap { show, name in
            OfflineRows.decode(WatchlistItem.self, row(userID, show: show, name: name, extra: [
                "added_at": timestamp(daysAgo: Show.watchlistDaysAgo, now: now)
            ]))
        }
    }

    static func ratings(userID: UUID, now: Date) -> [ShowRating] {
        [(Show.severance, "Severance", Show.severanceRating), (Show.andor, "Andor", Show.andorRating)].compactMap { show, name, rating in
            OfflineRows.decode(ShowRating.self, row(userID, show: show, name: name, extra: [
                "rating": rating, "rated_at": timestamp(daysAgo: Show.severanceDaysAgo, now: now)
            ]))
        }
    }

    private static func episode(_ userID: UUID, of show: SeededShow, _ key: EpisodeKey, now: Date) -> EpisodeWatched? {
        let watchedAt = timestamp(daysAgo: show.daysAgo, now: now)
        return OfflineRows.decode(EpisodeWatched.self, row(userID, show: show.id, name: show.name, extra: [
            "show_total_episodes": show.total, "season_number": key.season, "episode_number": key.episode, "episode_name": NSNull(),
            "watched_at": watchedAt, "watched_at_unknown": false, "runtime_minutes": NSNull(), "created_at": watchedAt
        ]))
    }

    private static func row(_ userID: UUID, show: Int, name: String, extra: [String: Any]) -> [String: Any] {
        let base: [String: Any] = [
            "id": UUID().uuidString, "user_id": userID.uuidString, "show_id": show, "show_name": name, "show_poster_path": NSNull()
        ]
        return base.merging(extra) { _, new in new }
    }

    private static func timestamp(daysAgo: Int, now: Date) -> String {
        OfflineRows.timestamp(now.addingTimeInterval(-TimeInterval(daysAgo) * Show.secondsPerDay))
    }
}

/// A show the scenario has watched part of, and how long ago.
private nonisolated struct SeededShow {
    let id: Int
    let name: String
    let total: Int
    let daysAgo: Int
}
