import Foundation
import TVBoxData

/// Spells a show's claims out as the episodes TMDB knows, fetching only the seasons they need and leaving out what hasn't aired.
nonisolated struct EpisodeSpeller: Sendable {
    let tmdb: any TmdbService
    let now: @Sendable () -> Date

    func episodes(_ claims: [WatchClaim], of match: MatchedShow) async -> [ImportedEpisode] {
        let numbers = match.seasons.map(\.seasonNumber).filter { $0 > 0 }
        var seasons = await load(Set(claims.flatMap { Self.needed(by: $0.span, among: numbers) }), of: match.show.id)
        // A service can number seasons its own way, so an episode not where it said is looked for in the others.
        if claims.contains(where: { Self.isMissing($0.span, from: seasons) }) {
            seasons.merge(await load(Set(numbers).subtracting(seasons.keys), of: match.show.id)) { kept, _ in kept }
        }
        let id = ImportedShowID(tmdb: match.show.id, tvdb: nil, title: match.show.name)
        let watches = claims.flatMap { claim in
            episodes(for: claim.span, in: seasons).map { episode in
                ImportedEpisode(show: id, season: episode.season, episode: episode.number, watchedAt: claim.watchedAt,
                                runtimeMinutes: episode.runtime)
            }
        }
        return ImportedHistory(source: .document, watches: watches).shows.first?.episodes ?? []
    }

    /// Every aired episode of these seasons, by season; one TMDB couldn't read is missing, so it can be asked for again.
    func seasons(_ numbers: Set<Int>, of match: MatchedShow) async -> [Int: [ImportedEpisode]] {
        let id = ImportedShowID(tmdb: match.show.id, tvdb: nil, title: match.show.name)
        return await load(numbers, of: match.show.id).mapValues { episodes in
            aired(episodes).map { episode in
                ImportedEpisode(show: id, season: episode.season, episode: episode.number, watchedAt: nil, runtimeMinutes: episode.runtime)
            }
        }
    }

    private func load(_ numbers: Set<Int>, of showID: Int) async -> [Int: [TmdbEpisode]] {
        await boundedResults(for: numbers.sorted()) { number in
            try? await tmdb.seasonDetail(showID: showID, seasonNumber: number).episodes
        }
    }

    private static func needed(by span: WatchClaim.Span, among numbers: [Int]) -> [Int] {
        switch span {
        case let .episodes(season, _, _), let .season(season): [season]
        case let .titled(season, _): season.map { [$0] } ?? numbers
        case .show: numbers
        case .unspecified: []
        }
    }

    private static func isMissing(_ span: WatchClaim.Span, from seasons: [Int: [TmdbEpisode]]) -> Bool {
        guard case let .titled(season, name) = span else { return false }
        return episode(named: name, season: season, in: seasons) == nil
    }

    /// The episode by this name, in the season given first, then in any other.
    private static func episode(named name: String, season: Int?, in seasons: [Int: [TmdbEpisode]]) -> TmdbEpisode? {
        let key = TitleKey(name)
        let numbers = seasons.keys.sorted { ($0 == season ? 0 : $0) < ($1 == season ? 0 : $1) }
        return numbers.lazy.flatMap { seasons[$0] ?? [] }.first { TitleKey($0.name).isLike(key) }
    }

    /// A run in a season TMDB couldn't read is taken as written.
    private func episodes(for span: WatchClaim.Span, in seasons: [Int: [TmdbEpisode]]) -> [SpelledEpisode] {
        switch span {
        case let .episodes(season, first, last):
            guard let known = seasons[season] else {
                return (first ... last).map { SpelledEpisode(season: season, number: $0, runtime: nil) }
            }
            return known.filter { (first ... last).contains($0.episodeNumber) }.map(SpelledEpisode.init)
        case let .season(season): return aired(seasons[season] ?? [])
        case .show: return seasons.keys.sorted().flatMap { aired(seasons[$0] ?? []) }
        case let .titled(season, name):
            return Self.episode(named: name, season: season, in: seasons).map { [SpelledEpisode($0)] } ?? []
        case .unspecified: return []
        }
    }

    private func aired(_ episodes: [TmdbEpisode]) -> [SpelledEpisode] {
        episodes.filter { episode in episode.airDate.map { !AirDates.isFuture($0, now: now()) } ?? false }.map(SpelledEpisode.init)
    }
}

/// One episode a claim spells out, with its length when TMDB knows it.
private nonisolated struct SpelledEpisode {
    let season: Int
    let number: Int
    let runtime: Int?

    init(season: Int, number: Int, runtime: Int?) {
        self.season = season
        self.number = number
        self.runtime = runtime
    }

    init(_ episode: TmdbEpisode) {
        self.init(season: episode.seasonNumber, number: episode.episodeNumber, runtime: episode.runtime)
    }
}
