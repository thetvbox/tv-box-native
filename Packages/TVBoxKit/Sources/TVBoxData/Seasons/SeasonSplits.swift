import Foundation

/// Converts between TMDB's season numbering and the streamer's, for shows whose TMDB seasons the streamer splits.
public nonisolated enum SeasonSplits {
    /// TMDB seasons whose episodes add up exactly to two or more consecutive streamer seasons, stopping where the two disagree.
    public static func detect(tmdbSeasons: [TmdbSeasonSummary], streamerSeasonSizes: [Int]) -> [SeasonSplit] {
        let regular = tmdbSeasons.filter { $0.seasonNumber > 0 }.sorted { $0.seasonNumber < $1.seasonNumber }
        var splits: [SeasonSplit] = []
        var next = 0
        for season in regular {
            var parts: [Int] = []
            while parts.reduce(0, +) < season.episodeCount, next < streamerSeasonSizes.count {
                parts.append(streamerSeasonSizes[next])
                next += 1
            }
            guard season.episodeCount > 0, parts.reduce(0, +) == season.episodeCount else { break }
            if parts.count >= DataLimits.seasonSplitMinimumParts {
                splits.append(SeasonSplit(tmdbSeason: season.seasonNumber, partSizes: parts))
            }
        }
        return splits
    }

    /// The streamer's season and episode for a TMDB one; episodes past a split's last part stay in that part.
    public static func toDisplay(_ key: EpisodeKey, splits: [SeasonSplit]) -> EpisodeKey {
        var shift = 0
        for split in Self.sorted(splits) {
            if split.tmdbSeason > key.season { break }
            if split.tmdbSeason == key.season {
                var preceding = 0
                var index = 0
                while index < split.partSizes.count - 1, key.episode > preceding + split.partSizes[index] {
                    preceding += split.partSizes[index]
                    index += 1
                }
                return EpisodeKey(season: key.season + shift + index, episode: key.episode - preceding)
            }
            shift += split.partSizes.count - 1
        }
        return EpisodeKey(season: key.season + shift, episode: key.episode)
    }

    /// Which TMDB season a streamer season comes from, and where in it the streamer season starts and ends.
    public static func part(forDisplaySeason season: Int, splits: [SeasonSplit]) -> SeasonPart {
        var shift = 0
        for split in Self.sorted(splits) {
            let first = split.tmdbSeason + shift
            if season < first { break }
            let last = first + split.partSizes.count - 1
            if season <= last {
                let index = season - first
                let isLastPart = index == split.partSizes.count - 1
                return SeasonPart(
                    tmdbSeason: split.tmdbSeason,
                    episodeOffset: split.partSizes.prefix(index).reduce(0, +),
                    size: isLastPart ? nil : split.partSizes[index]
                )
            }
            shift += split.partSizes.count - 1
        }
        return SeasonPart(tmdbSeason: season - shift, episodeOffset: 0, size: nil)
    }

    /// The TMDB season and episode for a streamer one.
    public static func toTmdb(_ key: EpisodeKey, splits: [SeasonSplit]) -> EpisodeKey {
        let location = Self.part(forDisplaySeason: key.season, splits: splits)
        return EpisodeKey(season: location.tmdbSeason, episode: key.episode + location.episodeOffset)
    }

    /// A show's season list in the streamer's numbering, each split part a season of its own.
    public static func split(_ show: TmdbShowDetail, using splits: [SeasonSplit]) -> TmdbShowDetail {
        guard !splits.isEmpty else { return show }
        let splitBySeason = Dictionary(uniqueKeysWithValues: Self.sorted(splits).map { ($0.tmdbSeason, $0) })
        let seasons = show.seasons.sorted { $0.seasonNumber < $1.seasonNumber }.flatMap { season -> [TmdbSeasonSummary] in
            guard season.seasonNumber > 0 else { return [season] }
            let first = toDisplay(EpisodeKey(season: season.seasonNumber, episode: 1), splits: splits).season
            guard let split = splitBySeason[season.seasonNumber] else {
                return [season.renumbered(id: season.id, number: first, episodeCount: season.episodeCount, airDate: season.airDate)]
            }
            let listed = split.partSizes.dropLast().reduce(0, +)
            return split.partSizes.enumerated().map { index, size in
                let isLastPart = index == split.partSizes.count - 1
                return season.renumbered(
                    id: season.id * DataLimits.seasonSplitIDMultiplier + index,
                    number: first + index,
                    episodeCount: isLastPart ? max(season.episodeCount - listed, 0) : size,
                    airDate: index == 0 ? season.airDate : nil
                )
            }
        }
        return show.withSeasons(seasons)
    }

    /// One streamer season cut from its TMDB season, with every episode renumbered to match.
    public static func split(_ detail: TmdbSeasonDetail, using splits: [SeasonSplit], displaySeason: Int) -> TmdbSeasonDetail {
        guard !splits.isEmpty else { return detail }
        let location = Self.part(forDisplaySeason: displaySeason, splits: splits)
        let episodes = detail.episodes
            .filter { location.contains(episode: $0.episodeNumber) }
            .map { $0.renumbered(season: displaySeason, episode: $0.episodeNumber - location.episodeOffset) }
        return detail.renumbered(
            id: location.isWholeSeason ? detail.id : detail.id * DataLimits.seasonSplitIDMultiplier + displaySeason,
            number: displaySeason,
            airDate: episodes.first?.airDate ?? (location.isWholeSeason ? detail.airDate : nil),
            episodes: episodes
        )
    }

    /// Splits in TMDB order, one per season; a season recorded twice keeps its first record.
    private static func sorted(_ splits: [SeasonSplit]) -> [SeasonSplit] {
        var seen = Set<Int>()
        return splits.filter { seen.insert($0.tmdbSeason).inserted }.sorted { $0.tmdbSeason < $1.tmdbSeason }
    }
}
