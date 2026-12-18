import Foundation
import TVBoxCore
import TVBoxData

extension ShowDetailModel {
    /// The member's own watch of each episode they've marked, by episode.
    public var watches: [EpisodeKey: EpisodeWatched] {
        Dictionary(library.watched.episodes(forShow: showID).map { ($0.key, $0) }) { first, _ in first }
    }

    /// True for an unwatched episode after the next one to watch, whose name, still, and synopsis could give the story away.
    public func mightSpoil(_ episode: TmdbEpisode, after next: EpisodeKey?, watched: Set<EpisodeKey>) -> Bool {
        guard let next, !watched.contains(episode.key), !revealedEpisodes.contains(episode.key) else { return false }
        return episode.key > next
    }

    /// Shows an episode's name, still, and synopsis despite Hide Spoilers, in the list and on its page.
    public func reveal(_ episode: TmdbEpisode) {
        revealedEpisodes.insert(episode.key)
    }

    /// The member's undo, for a page shown over the tab that usually offers it.
    public var undo: UndoSlot { library.undo }

    /// Who else in the group has watched an episode, for its page.
    public func groupWatches(of episode: TmdbEpisode) -> EpisodeGroupModel {
        EpisodeGroupModel(showID: showID, episode: episode.key, userID: user.id, backend: services.groupWatched)
    }
}
