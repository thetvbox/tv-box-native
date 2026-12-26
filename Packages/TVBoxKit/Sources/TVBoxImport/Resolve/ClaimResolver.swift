import Foundation
import TVBoxData

/// What was found: the shows on TMDB, and the names it has no show by.
nonisolated struct Resolution: Sendable {
    var shows: [ReviewedShow] = []
    var missing: [MissingShow] = []
    /// Whether TMDB couldn't be asked about some of them.
    var lookupFailed = false
}

/// Finds the shows that were read on TMDB and keeps only what's relevant: stray lines that aren't shows never reach the review.
nonisolated struct ClaimResolver: Sendable {
    let matcher: ShowMatcher
    let speller: EpisodeSpeller

    /// A show's claims, found on TMDB; the `found` closure hears each show as soon as it's matched.
    @concurrent
    func resolve(
        claims: [WatchClaim],
        known: ImportedHistory?,
        found: @escaping @Sendable (ShowRef) async -> Void
    ) async -> Resolution {
        let groups = Self.grouped(claims)
        let lookups = await boundedResults(for: Array(groups.indices)) { index in
            await matcher.lookUp(ImportedShowID(tmdb: nil, tvdb: nil, title: groups[index].title), year: groups[index].year)
        }
        let matches = lookups.compactMapValues(\.match)
        let isList = Self.isList(groups, matches: matches)
        // One name brought alone was meant, so it may be spelled a little wrong, as a list's may.
        let mayBeClose = isList || groups.count == 1
        let kept = groups.indices.filter { index in
            matches[index].map { groups[index].isRelevant(as: $0, inList: mayBeClose) } ?? false
        }
        let reviewed = await boundedResults(for: kept) { index -> ReviewedShow? in
            guard let match = matches[index] else { return nil }
            await found(match.show)
            return await review(groups[index].claims, as: match)
        }
        var resolution = await resolveKnown(known, found: found)
        resolution.lookupFailed = resolution.lookupFailed || lookups.values.contains(where: \.isFailure)
        resolution.shows = Self.merged(resolution.shows + kept.compactMap { reviewed[$0] })
        resolution.missing += groups.indices.filter { matches[$0] == nil && groups[$0].isWorthFinding(inList: isList) }.map {
            MissingShow(title: groups[$0].title, claims: groups[$0].claims)
        }
        return resolution
    }

    func review(_ claims: [WatchClaim], as match: MatchedShow) async -> ReviewedShow {
        ReviewedShow(match: match, episodes: await speller.episodes(claims, of: match), claims: claims)
    }

    /// The same claims read as another show, when the member picks one of the alternatives.
    func review(_ claims: [WatchClaim], asShow id: Int) async -> ReviewedShow? {
        guard let match = await matcher.matched(id: id) else { return nil }
        return await review(claims, as: match)
    }

    /// Whether what was brought is a list of shows: more of its names are shows than aren't, unlike a web page or a poster's small print.
    private static func isList(_ groups: [ClaimGroup], matches: [Int: MatchedShow]) -> Bool {
        let shows = groups.indices.count { index in matches[index]?.isNamed(groups[index].title) == true }
        return shows > groups.count - shows
    }

    /// A tracker's export, whose shows carry ids and whose episodes are taken as the tracker logged them.
    private func resolveKnown(_ history: ImportedHistory?, found: @escaping @Sendable (ShowRef) async -> Void) async -> Resolution {
        var resolution = Resolution()
        guard let history else { return resolution }
        let lookups = await boundedResults(for: history.shows.map(\.id)) { show in await matcher.lookUp(show) }
        resolution.lookupFailed = lookups.values.contains(where: \.isFailure)
        for imported in history.shows {
            guard let match = lookups[imported.id]?.match else {
                resolution.missing.append(MissingShow(title: imported.id.title, episodes: imported.episodes))
                continue
            }
            await found(match.show)
            resolution.shows.append(ReviewedShow(match: match, episodes: imported.episodes, claims: []).confirmed)
        }
        return resolution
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

    /// Whether the source said something was watched, rather than only writing a name.
    private var saysWatched: Bool {
        claims.contains { $0.span != .unspecified && !$0.isGuess }
    }

    private var isGuess: Bool {
        claims.allSatisfy(\.isGuess)
    }

    /// A show said to be watched may be spelled a little wrong; a bare name has to be exact, or stand in a list of shows.
    func isRelevant(as match: MatchedShow, inList: Bool) -> Bool {
        if saysWatched { return true }
        return isGuess ? match.isNamed(title) && inList : match.isNamed(title) || inList
    }

    /// A name TMDB has no show by is worth showing when something was watched, or when it stands in a list of shows.
    func isWorthFinding(inList: Bool) -> Bool {
        saysWatched || (inList && !isGuess)
    }
}
