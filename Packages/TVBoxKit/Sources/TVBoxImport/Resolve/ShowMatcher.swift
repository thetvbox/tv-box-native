import Foundation
import TVBoxData

/// A show found on TMDB, with its seasons for working out episodes, and other shows the name could mean when it isn't clear.
nonisolated struct MatchedShow: Equatable, Sendable {
    let show: ShowRef
    let totalEpisodes: Int?
    /// Other shows the name could mean, best first; empty when TMDB had one clear match.
    let alternatives: [ShowRef]
    /// False when the name only came close, or more than one show has it, so the match is worth a look.
    let isExact: Bool
    let seasons: [TmdbSeasonSummary]
    var year: Int?

    /// Whether it goes by exactly this name, so a near miss isn't taken for it.
    func isNamed(_ name: String) -> Bool {
        TitleKey(show.name).withoutArticle == TitleKey(name).withoutArticle
    }
}

/// Finds a show on TMDB: by its TMDB id, else its TVDB id, else its name, exactly when it can and closely when it must.
nonisolated struct ShowMatcher: Sendable {
    let tmdb: any TmdbService

    /// Every show that could be found, a few at a time; shows TMDB doesn't know are left out.
    func match(_ shows: [ImportedShowID]) async -> [ImportedShowID: MatchedShow] {
        await boundedResults(for: shows) { show in await match(show) }
    }

    func match(_ show: ImportedShowID, year: Int? = nil) async -> MatchedShow? {
        guard let found = await find(show, year: year) else { return nil }
        return await matched(id: found.id, alternatives: found.alternatives, isExact: found.isExact)
    }

    /// The show by its TMDB id, as when the member picks one of the alternatives.
    func matched(id: Int, alternatives: [ShowRef] = [], isExact: Bool = true) async -> MatchedShow? {
        guard let detail = try? await tmdb.showDetail(id: id) else { return nil }
        return MatchedShow(
            show: detail.ref, totalEpisodes: detail.numberOfEpisodes, alternatives: alternatives, isExact: isExact, seasons: detail.seasons,
            year: TmdbShowSummary(detail).firstYear
        )
    }

    private func find(_ show: ImportedShowID, year: Int?) async -> Found? {
        if let id = show.tmdb { return Found(id: id, alternatives: [], isExact: true) }
        if let tvdb = show.tvdb, let found = try? await tmdb.findShow(tvdbID: tvdb) {
            return Found(id: found.id, alternatives: [], isExact: true)
        }
        guard !show.title.isEmpty, let results = try? await tmdb.searchShows(query: show.title), !results.isEmpty else { return nil }
        return Self.best(of: results, for: show.title, year: year)
    }

    /// The one show with this exact name (and year, when given); else the closest name, with the others to pick from.
    static func best(of results: [TmdbShowSummary], for title: String, year: Int?) -> Found? {
        let key = TitleKey(title).withoutArticle
        let same = results.filter { TitleKey($0.name).withoutArticle == key }
        if let year, let dated = same.first(where: { $0.firstYear == year }) { return Found(id: dated.id, alternatives: [], isExact: true) }
        if same.count == 1, let only = same.first { return Found(id: only.id, alternatives: [], isExact: true) }
        let ranked = same.isEmpty ? results.filter { TitleKey($0.name).similarity(to: TitleKey(title)) >= ImportConstants.closeName } : same
        guard let best = ranked.first else { return nil }
        let others = (ranked.dropFirst() + results.filter { result in !ranked.contains { $0.id == result.id } })
        return Found(id: best.id, alternatives: others.prefix(ImportConstants.alternatives).map(\.ref), isExact: false)
    }

    /// The show picked from TMDB's results, the others it could be, and whether its name matched exactly.
    struct Found: Equatable {
        let id: Int
        let alternatives: [ShowRef]
        let isExact: Bool
    }
}

nonisolated extension TitleKey {
    /// How alike two names are, from 0 to 1, by the edits that turn one into the other; forgives typos and OCR slips.
    func similarity(to other: TitleKey) -> Double {
        let left = Array(withoutArticle.joined(separator: " ")), right = Array(other.withoutArticle.joined(separator: " "))
        let longest = max(left.count, right.count)
        guard longest > 0 else { return 0 }
        var previous = Array(0 ... right.count)
        for (row, character) in left.enumerated() {
            var current = [row + 1]
            for (column, other) in right.enumerated() {
                current.append(min(previous[column + 1] + 1, current[column] + 1, previous[column] + (character == other ? 0 : 1)))
            }
            previous = current
        }
        return 1 - Double(previous[right.count]) / Double(longest)
    }
}
