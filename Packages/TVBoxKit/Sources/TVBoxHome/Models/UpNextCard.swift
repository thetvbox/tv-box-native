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

    /// True when the next episode aired in the last week.
    public var hasNewEpisode: Bool {
        if case .ready(_, isNew: true) = status { return true }
        return false
    }
}
