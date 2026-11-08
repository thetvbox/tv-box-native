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
    /// The same show with a new season list.
    nonisolated func withSeasons(_ seasons: [TmdbSeasonSummary]) -> TmdbShowDetail {
        TmdbShowDetail(
            id: id,
            name: name,
            overview: overview,
            posterPath: posterPath,
            backdropPath: backdropPath,
            firstAirDate: firstAirDate,
            genres: genres,
            numberOfSeasons: seasons.filter { $0.seasonNumber > 0 }.count,
            numberOfEpisodes: numberOfEpisodes,
            status: status,
            originCountry: originCountry,
            originalLanguage: originalLanguage,
            seasons: seasons,
            externalIDs: externalIDs
        )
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
            runtime: runtime
        )
    }
}

extension TmdbSeasonDetail {
    /// The same season under a new number with the given episodes.
    nonisolated func renumbered(id: Int, number: Int, airDate: String?, episodes: [TmdbEpisode]) -> TmdbSeasonDetail {
        TmdbSeasonDetail(id: id, seasonNumber: number, name: seasonName(number), airDate: airDate, episodes: episodes)
    }
}
