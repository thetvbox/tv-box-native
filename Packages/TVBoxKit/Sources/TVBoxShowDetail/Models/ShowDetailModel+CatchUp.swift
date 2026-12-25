import Foundation
import TVBoxData

extension ShowDetailModel {
    /// Catch Me Up is offered once something's watched, where Apple Intelligence can write.
    public var canCatchUp: Bool {
        services.catchUp.isAvailable && show != nil && !watchedKeys.isEmpty
    }

    /// The furthest episode watched, which is where the retelling stops.
    public var lastWatched: EpisodeKey? {
        watchedKeys.max { ($0.season, $0.episode) < ($1.season, $1.episode) }
    }

    /// A retelling up to the last watched episode, from the summaries of the most recent ones watched.
    public func makeCatchUp() -> CatchUpModel {
        CatchUpModel(showName: show?.name ?? "", overview: show?.overview, writer: services.catchUp) { [self] in
            try await catchUpEpisodes()
        }
    }

    /// The latest watched episodes, oldest first, from the most recent seasons watched.
    private func catchUpEpisodes() async throws -> [TmdbEpisode] {
        let watched = watchedKeys
        let seasons = Set(watched.map(\.season)).sorted(by: >).prefix(ShowDetailConstants.catchUpSeasons)
        let episodes = try await loadSeasons(Array(seasons.reversed()))
            .flatMap(\.episodes)
            .filter { watched.contains(EpisodeKey(season: $0.seasonNumber, episode: $0.episodeNumber)) }
            .sorted { ($0.seasonNumber, $0.episodeNumber) < ($1.seasonNumber, $1.episodeNumber) }
        return Array(episodes.suffix(ShowDetailConstants.catchUpEpisodes))
    }
}
