import Foundation
import TVBoxData

/// The one thing there is to do next with a show, which its page leads with.
public nonisolated enum WatchStep: Hashable, Sendable {
    case loading
    /// An episode is out to watch; `isFirst` when nothing of the show has been watched.
    case watch(TmdbEpisode, isFirst: Bool)
    /// Everything out so far is watched, and this episode airs on the day, or on one nobody has announced.
    case airs(TmdbEpisode, on: Date?)
    /// Everything there is so far has been watched.
    case caughtUp
    /// All of a show that has ended is watched.
    case finished
    /// The show has no episodes to watch yet.
    case nothingYet
}

public extension ShowDetailModel {
    /// What the page leads with, worked out from the season in progress.
    var step: WatchStep {
        guard let show, (show.numberOfEpisodes ?? 0) > 0, let current = progress?.currentSeasonNumber else { return .nothingYet }
        if tracking.isFinished { return show.hasEnded ? .finished : .caughtUp }
        guard let season = seasonDetails[current] else { return seasonError == nil ? .loading : .caughtUp }
        // The same reading as Home's tile, so the two never tell a member different things.
        return switch UpNext.status(in: season, watched: watchedKeys, corrected: correctedAirDates, now: services.now()) {
        case let .ready(episode, _): .watch(episode, isFirst: watchedKeys.isEmpty)
        case let .airs(episode, day): .airs(episode, on: day)
        case .caughtUp: .caughtUp
        }
    }

    /// Whether the member has started the show, by watching some of it or saying so; until then it's one to save for later.
    var isUnderWay: Bool {
        tracking.watchedCount > 0 || tracking.isNowWatching
    }

    /// Whether marking the season on screen would mark anything.
    var canMarkSeason: Bool {
        let watched = watchedKeys
        return airedForBulk(selectedSeasonDetail?.episodes ?? []).contains { !watched.contains($0.key) }
    }

    /// How much of the season on screen is watched.
    var selectedSegment: SeasonSegment? {
        progress?.segments.first { $0.seasonNumber == selectedSeason }
    }
}
