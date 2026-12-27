import Foundation
import TVBoxData

/// One show the member is partway through, with where they are in it once its seasons have loaded.
public nonisolated struct UpNextCard: Identifiable, Equatable, Sendable {
    public let activity: ShowActivity
    public let show: TmdbShowDetail?
    public let progress: SeasonProgress?
    public let status: UpNextStatus?
    public let provider: ResolvedProvider?
    public let failedToLoad: Bool

    public var id: Int { activity.showID }

    public var name: String { show?.name ?? activity.showName }

    public var posterPath: String? { show?.posterPath ?? activity.showPosterPath }

    /// The aired episode waiting to be watched, if there is one.
    public var readyEpisode: TmdbEpisode? {
        if case .ready(let episode, _) = status { return episode }
        return nil
    }

    /// True for a show started with nothing marked yet and more than one episode of it out, whose watcher may be partway through already.
    public var mayBePartway: Bool {
        guard let first = readyEpisode, let progress, progress.segments.allSatisfy({ $0.watched == 0 }) else { return false }
        return progress.segments.reduce(0) { $0 + $1.total } > 1 && first.key.episode == 1
    }

    /// True while the show has an episode out to watch, or Home is still working out where the member is in it.
    public var isUpNext: Bool {
        switch status {
        case .ready, nil: true
        case .airs, .caughtUp: false
        }
    }

    /// True when the next episode has a day it airs.
    public var hasAirDate: Bool {
        if case .airs(_, on: .some) = status { return true }
        return false
    }

    /// What came out in the last week that the member hasn't started: a new season, or the week's episode.
    public var news: EpisodeNews? {
        if case .ready(_, let news) = status { return news }
        return nil
    }
}
