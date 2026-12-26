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

    /// Looks for a show, telling one TMDB doesn't know from one it couldn't be asked about.
    func lookUp(_ show: ImportedShowID, year: Int? = nil) async -> ShowLookup {
        do {
            guard let found = try await find(show, year: year) else { return .unknown }
            return .found(try await matched(found))
        } catch DataError.notFound {
            return .unknown
        } catch {
            return .failed
        }
    }

    func match(_ show: ImportedShowID) async -> MatchedShow? {
        await lookUp(show).match
    }

    /// The show by its TMDB id, as when the member picks one of the alternatives.
    func matched(id: Int) async -> MatchedShow? {
        try? await matched(Found(id: id, alternatives: [], isExact: true))
    }

    private func matched(_ found: Found) async throws -> MatchedShow {
        let detail = try await tmdb.showDetail(id: found.id)
        return MatchedShow(
            show: detail.ref, totalEpisodes: detail.numberOfEpisodes, alternatives: found.alternatives, isExact: found.isExact,
            seasons: detail.seasons, year: TmdbShowSummary(detail).firstYear
        )
    }

    private func find(_ show: ImportedShowID, year: Int?) async throws -> Found? {
        if let id = show.tmdb { return Found(id: id, alternatives: [], isExact: true) }
        if let tvdb = show.tvdb, let found = try await tmdb.findShow(tvdbID: tvdb) {
            return Found(id: found.id, alternatives: [], isExact: true)
        }
        guard !show.title.isEmpty else { return nil }
        return Self.best(of: try await tmdb.searchShows(query: show.title), for: show.title, year: year)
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

/// How looking for one show went.
nonisolated enum ShowLookup: Sendable {
    case found(MatchedShow)
    case unknown
    case failed

    var match: MatchedShow? {
        if case let .found(match) = self { match } else { nil }
    }

    var isFailure: Bool {
        if case .failed = self { true } else { false }
    }
}
