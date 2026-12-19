import Foundation
import TVBoxData

/// Turns what was read into episodes TMDB confirms, spelling out runs, seasons, and whole shows, and leaving out what didn't air.
nonisolated struct ClaimResolver: Sendable {
    let matcher: ShowMatcher
    let now: @Sendable () -> Date

    /// A show's claims, found on TMDB; the `found` closure hears each show as soon as it's matched.
    func resolve(
        claims: [WatchClaim],
        known: ImportedHistory?,
        found: @escaping @Sendable (ShowRef) async -> Void
    ) async -> (shows: [ReviewedShow], unmatched: [String]) {
        let groups = Self.grouped(claims)
        let resolved = await boundedResults(for: Array(groups.indices)) { index -> ReviewedShow? in
            let group = groups[index]
            guard let match = await matcher.match(ImportedShowID(tmdb: nil, tvdb: nil, title: group.title), year: group.year) else {
                return nil
            }
            await found(match.show)
            return await review(group.claims, as: match)
        }
        let knownShows = await resolveKnown(known, found: found)
        let unmatched = groups.indices.filter { resolved[$0] == nil }.map { groups[$0].title } + knownShows.unmatched
        return (Self.merged(knownShows.shows + groups.indices.compactMap { resolved[$0] }), unmatched)
    }

    /// The same claims read as another show, when the member picks one of the alternatives.
    func review(_ claims: [WatchClaim], asShow id: Int) async -> ReviewedShow? {
        guard let match = await matcher.matched(id: id) else { return nil }
        return await review(claims, as: match)
    }

    /// Spells out each claim as aired episodes, fetching only the seasons the claims need.
    func review(_ claims: [WatchClaim], as match: MatchedShow) async -> ReviewedShow {
        let needed = Set(claims.flatMap { claim -> [Int] in
            switch claim.span {
            case let .episodes(season, _, _), let .season(season): [season]
            case .show: match.seasons.map(\.seasonNumber).filter { $0 > 0 }
            case .unspecified: []
            }
        })
        var seasons: [Int: [TmdbEpisode]] = [:]
        for number in needed.sorted() {
            seasons[number] = try? await matcher.tmdb.seasonDetail(showID: match.show.id, seasonNumber: number).episodes
        }
        let id = ImportedShowID(tmdb: match.show.id, tvdb: nil, title: match.show.name)
        let watches = claims.flatMap { claim in
            episodes(for: claim.span, in: seasons).map { episode in
                ImportedEpisode(show: id, season: episode.seasonNumber, episode: episode.episodeNumber, watchedAt: claim.watchedAt,
                                runtimeMinutes: episode.runtime)
            }
        }
        let episodes = ImportedHistory(source: .document, watches: watches).shows.first?.episodes ?? []
        return ReviewedShow(show: match.show, totalEpisodes: match.totalEpisodes, episodes: episodes, alternatives: match.alternatives,
                            isUncertain: !match.isExact, claims: claims)
    }

    /// The episodes a span names that TMDB knows and that aired; a run in a season TMDB couldn't read is taken as written.
    private func episodes(for span: WatchClaim.Span, in seasons: [Int: [TmdbEpisode]]) -> [SpelledEpisode] {
        let aired = { (episodes: [TmdbEpisode]) in
            episodes.filter { episode in episode.airDate.map { !AirDates.isFuture($0, now: now()) } ?? false }.map(SpelledEpisode.init)
        }
        switch span {
        case let .episodes(season, first, last):
            guard let known = seasons[season] else {
                return (first ... last).map { SpelledEpisode(seasonNumber: season, episodeNumber: $0, runtime: nil) }
            }
            return known.filter { (first ... last).contains($0.episodeNumber) }.map(SpelledEpisode.init)
        case let .season(season): return aired(seasons[season] ?? [])
        case .show: return seasons.keys.sorted().flatMap { aired(seasons[$0] ?? []) }
        case .unspecified: return []
        }
    }

    /// A tracker's export, whose shows carry ids and whose episodes are taken as the tracker logged them.
    private func resolveKnown(
        _ history: ImportedHistory?, found: @escaping @Sendable (ShowRef) async -> Void
    ) async -> (shows: [ReviewedShow], unmatched: [String]) {
        guard let history else { return ([], []) }
        let matches = await matcher.match(history.shows.map(\.id))
        var shows: [ReviewedShow] = []
        var unmatched: [String] = []
        for imported in history.shows {
            guard let match = matches[imported.id] else {
                unmatched.append(imported.id.title)
                continue
            }
            await found(match.show)
            shows.append(ReviewedShow(show: match.show, totalEpisodes: match.totalEpisodes, episodes: imported.episodes,
                                      alternatives: [], isUncertain: false, claims: []))
        }
        return (shows, unmatched)
    }

    /// Claims grouped by show name and year, in the order shows first appear.
    private static func grouped(_ claims: [WatchClaim]) -> [ClaimGroup] {
        var groups: [ClaimGroup] = []
        var index: [String: Int] = [:]
        for claim in claims {
            let key = TitleKey(claim.title).withoutArticle.joined(separator: " ") + "|\(claim.year.map(String.init) ?? "")"
            if let at = index[key] {
                groups[at].claims.append(claim)
            } else {
                index[key] = groups.count
                groups.append(ClaimGroup(title: claim.title, year: claim.year, claims: [claim]))
            }
        }
        return groups
    }

    /// Shows that turned out to be the same TMDB show, from two names or two sources, folded into one.
    static func merged(_ shows: [ReviewedShow]) -> [ReviewedShow] {
        var order: [Int] = []
        var byID: [Int: ReviewedShow] = [:]
        for show in shows {
            guard let earlier = byID[show.id] else {
                order.append(show.id)
                byID[show.id] = show
                continue
            }
            byID[show.id] = earlier.adding(show)
        }
        return order.compactMap { byID[$0] }
    }
}

/// The claims about one show, by the name and year they gave it.
private nonisolated struct ClaimGroup: Sendable {
    let title: String
    let year: Int?
    var claims: [WatchClaim]
}

/// One episode a claim spells out, with its length when TMDB knows it.
private nonisolated struct SpelledEpisode {
    let seasonNumber: Int
    let episodeNumber: Int
    let runtime: Int?

    init(seasonNumber: Int, episodeNumber: Int, runtime: Int?) {
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.runtime = runtime
    }

    init(_ episode: TmdbEpisode) {
        self.init(seasonNumber: episode.seasonNumber, episodeNumber: episode.episodeNumber, runtime: episode.runtime)
    }
}
