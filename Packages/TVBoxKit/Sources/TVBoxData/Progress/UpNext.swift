import Foundation

/// What's new about the next episode of a show: a whole season to start, or the week's episode of one airing now.
public nonisolated enum EpisodeNews: Equatable, Sendable {
    case season
    case episode
}

/// Where a member stands with the next episode of a show they're watching.
public nonisolated enum UpNextStatus: Equatable, Sendable {
    /// Out and waiting to be watched, with what's new about it if it came out in the last week.
    case ready(TmdbEpisode, news: EpisodeNews?)
    /// Not out yet: it airs on the day, or on a day nobody has announced.
    case airs(TmdbEpisode, on: Date?)
    /// Every episode of the season is watched.
    case caughtUp

    /// The episode the status is about, if there is one.
    public var episode: TmdbEpisode? {
        switch self {
        case .ready(let episode, _), .airs(let episode, _): episode
        case .caughtUp: nil
        }
    }
}

/// An episode airing today or later, and the day it airs.
public nonisolated struct UpcomingAiring: Equatable, Sendable {
    public let episode: TmdbEpisode
    public let day: Date
}

/// Works out a season's next episode to watch and its next airing, judged by the effective air dates.
public nonisolated enum UpNext {
    /// The first unwatched episode of the season and whether it's out yet.
    public static func status(
        in season: TmdbSeasonDetail,
        watched: Set<EpisodeKey>,
        corrected: [EpisodeKey: String],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> UpNextStatus {
        let ordered = season.episodes.sorted { $0.episodeNumber < $1.episodeNumber }
        guard let next = ordered.first(where: { !watched.contains($0.key) }) else { return .caughtUp }
        let today = calendar.startOfDay(for: now)
        guard let day = airDay(of: next, corrected: corrected, calendar: calendar) else { return .airs(next, on: nil) }
        guard day <= today else { return .airs(next, on: day) }
        let windowStart = calendar.date(byAdding: .day, value: 1 - DataLimits.newEpisodeWindowDays, to: today) ?? today
        guard day >= windowStart else { return .ready(next, news: nil) }
        let before = ordered.last { $0.episodeNumber < next.episodeNumber }
        guard let before else { return .ready(next, news: next.seasonNumber > 1 ? .season : .episode) }
        // Episodes that came out together are a season being watched, not news each time the next one comes up.
        let cameTogether = airDay(of: before, corrected: corrected, calendar: calendar) == day
        return .ready(next, news: cameTogether ? nil : .episode)
    }

    /// The season's unwatched episodes airing today or later, in order.
    public static func airings(
        in season: TmdbSeasonDetail,
        watched: Set<EpisodeKey>,
        corrected: [EpisodeKey: String],
        now: Date = .now,
        calendar: Calendar = .current
    ) -> [UpcomingAiring] {
        let today = calendar.startOfDay(for: now)
        return season.episodes
            .filter { !watched.contains($0.key) }
            .compactMap { episode in
                airDay(of: episode, corrected: corrected, calendar: calendar).map { UpcomingAiring(episode: episode, day: $0) }
            }
            .filter { $0.day >= today }
            .sorted { ($0.day, $0.episode.episodeNumber) < ($1.day, $1.episode.episodeNumber) }
    }

    /// How many episodes of the season the member has yet to watch that are out before it, leaving out any without a day of their own.
    public static func unwatchedCount(
        before airing: UpcomingAiring,
        in season: TmdbSeasonDetail,
        watched: Set<EpisodeKey>,
        corrected: [EpisodeKey: String],
        calendar: Calendar = .current
    ) -> Int {
        season.episodes.count { episode in
            guard episode.episodeNumber < airing.episode.episodeNumber, !watched.contains(episode.key) else { return false }
            return airDay(of: episode, corrected: corrected, calendar: calendar).map { $0 < airing.day } ?? false
        }
    }

    private static func airDay(of episode: TmdbEpisode, corrected: [EpisodeKey: String], calendar: Calendar) -> Date? {
        AirDates.effective(for: episode, corrected: corrected).flatMap { AirDates.day($0, calendar: calendar) }
    }
}
