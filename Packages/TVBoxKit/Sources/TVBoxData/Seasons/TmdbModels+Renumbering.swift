import Foundation

/// The name the app gives a season in the streamer's numbering.
private nonisolated func seasonName(_ number: Int) -> String {
    String(localized: "Season \(number)", bundle: .module)
}

extension TmdbSeasonSummary {
    /// The same season under a new number, keeping its poster.
    nonisolated func renumbered(id: Int, number: Int, episodeCount: Int, airDate: String?) -> TmdbSeasonSummary {
        TmdbSeasonSummary(
            id: id,
            seasonNumber: number,
            name: seasonName(number),
            episodeCount: episodeCount,
            posterPath: posterPath,
            airDate: airDate
        )
    }
}

extension TmdbShowDetail {
    /// The same show with a new season list, and its last and next episodes numbered to match.
    nonisolated func withSeasons(_ seasons: [TmdbSeasonSummary], renumber: (EpisodeKey) -> EpisodeKey) -> TmdbShowDetail {
        TmdbShowDetail(
            id: id,
            name: name,
            overview: overview,
            posterPath: posterPath,
            backdropPath: backdropPath,
            firstAirDate: firstAirDate,
            genres: genres,
            numberOfSeasons: seasons.count { !$0.isSpecials },
            numberOfEpisodes: numberOfEpisodes,
            status: status,
            originCountry: originCountry,
            originalLanguage: originalLanguage,
            seasons: seasons,
            externalIDs: externalIDs,
            lastAiring: lastAiring?.renumbered(renumber),
            nextAiring: nextAiring?.renumbered(renumber)
        )
    }
}

extension TmdbAiring {
    /// The same episode in another numbering.
    nonisolated func renumbered(_ renumber: (EpisodeKey) -> EpisodeKey) -> TmdbAiring {
        let key = renumber(EpisodeKey(season: seasonNumber, episode: episodeNumber))
        return TmdbAiring(seasonNumber: key.season, episodeNumber: key.episode, airDate: airDate)
    }
}

extension TmdbEpisode {
    /// The same episode under a new season and episode number.
    nonisolated func renumbered(season: Int, episode: Int) -> TmdbEpisode {
        TmdbEpisode(
            id: id,
            episodeNumber: episode,
            seasonNumber: season,
            name: name,
            overview: overview,
            stillPath: stillPath,
            airDate: airDate,
            runtime: runtime,
            type: type
        )
    }
}

extension TmdbSeasonDetail {
    /// The same season under a new number with the given episodes.
    nonisolated func renumbered(id: Int, number: Int, airDate: String?, episodes: [TmdbEpisode]) -> TmdbSeasonDetail {
        TmdbSeasonDetail(id: id, seasonNumber: number, name: seasonName(number), airDate: airDate, episodes: episodes)
    }
}
