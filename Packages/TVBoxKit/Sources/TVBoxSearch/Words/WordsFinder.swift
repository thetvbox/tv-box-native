import Foundation
import TVBoxData

/// Turns terms into TMDB's filters and shows, looking up the keyword behind each theme.
nonisolated struct WordsFinder: Sendable {
    let tmdb: any TmdbService
    let providers: [TmdbProviderListItem]
    let region: String
    let year: Int

    /// The leftover words that TMDB knows as a keyword, as themes, and the ones it doesn't.
    func themes(in leftovers: [String]) async -> (found: [SearchTerm], unknown: [String]) {
        var found: [SearchTerm] = []
        var unknown: [String] = []
        for words in leftovers {
            if await keywords(for: words).isEmpty { unknown.append(words) } else { found.append(.theme(words)) }
        }
        return (found, unknown)
    }

    /// The shows that fit every term, most popular first; a show named after "like" leads with what TMDB recommends from it.
    func shows(for terms: [SearchTerm]) async throws -> [TmdbShowSummary] {
        guard let query = await query(for: terms) else { return [] }
        guard let like = terms.compactMap({ if case let .like(name) = $0 { name } else { nil } }).first else {
            return try await tmdb.discoverShows(matching: query)
        }
        guard let model = try await tmdb.searchShows(query: like).first else { return [] }
        return try await similar(to: model, matching: query)
    }

    /// Recommendations that fit the query, topped up with shows of the same genres; what a summary can't show is left to TMDB to check.
    private func similar(to model: TmdbShowSummary, matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        let recommended = try await tmdb.recommendations(showID: model.id).filter(query.allows)
        if !query.needsTMDB, recommended.count >= WordsConstants.enoughSimilar { return recommended }
        var wider = query
        if wider.genreIDs.isEmpty { wider.genreIDs = Array((model.genreIDs ?? []).prefix(WordsConstants.sharedGenres)) }
        let more = try await tmdb.discoverShows(matching: wider).filter { $0.id != model.id }
        guard query.needsTMDB else {
            let known = Set(recommended.map(\.id))
            return recommended + more.filter { !known.contains($0.id) }
        }
        let close = Set(recommended.map(\.id))
        return more.filter { close.contains($0.id) } + more.filter { !close.contains($0.id) }
    }

    /// The terms as one query, or nil when something asked for doesn't exist on TMDB, so nothing can match.
    private func query(for terms: [SearchTerm]) async -> ShowQuery? {
        var query = ShowQuery()
        for term in terms {
            switch term {
            case let .theme(name):
                let ids = await keywords(for: name)
                guard !ids.isEmpty else { return nil }
                query.keywordGroups.append(ids)
            case let .without(.theme(name)):
                query.excludedKeywordIDs += await keywords(for: name)
            case let .service(name):
                guard let provider = providers.first(where: { $0.providerName == name }) else { return nil }
                query.providerIDs.append(provider.providerID)
                query.region = region
            default:
                query.narrow(to: term)
            }
        }
        if let first = query.firstYear, first >= year - 1 { query.fewestVotes = ShowQuery.votesWhenNew }
        return query
    }

    /// TMDB's keywords holding the words whole, the exact one first, so "horror" also finds "folk horror"; "vampires" tries "vampire" too.
    func keywords(for words: String) async -> [Int] {
        for form in Self.forms(of: words) {
            let found = ((try? await tmdb.keywords(matching: form)) ?? []).map { (id: $0.id, key: SearchVocabulary.key($0.name)) }
            let wanted = SearchVocabulary.key(form)
            let whole = found.filter { " \($0.key) ".contains(" \(wanted) ") }
            if !whole.isEmpty {
                let exact = whole.filter { $0.key == wanted }
                return (exact + whole.filter { $0.key != wanted }).prefix(WordsConstants.mostKeywords).map(\.id)
            }
        }
        return []
    }

    /// The words as given, then without a plural ending.
    private static func forms(of words: String) -> [String] {
        guard words.hasSuffix(WordsConstants.plural), words.count > WordsConstants.shortestPlural else { return [words] }
        return [words, String(words.dropLast())]
    }
}

nonisolated extension ShowQuery {
    /// Adds a term that needs nothing looked up; a show to be like, a theme, and a service are the finder's to place.
    mutating func narrow(to term: SearchTerm) {
        switch term {
        case let .genre(genre): genreIDs.append(genre.id)
        case let .without(.genre(genre)): excludedGenreIDs.append(genre.id)
        case let .country(code): originCountry = code
        case let .language(code): originalLanguage = code
        case let .years(from, to): (firstYear, lastYear) = (from, to)
        case let .episodesUnder(minutes): longestEpisode = minutes
        case .miniseries: miniseriesOnly = true
        case .ended: endedOnly = true
        case let .rated(score): minimumScore = score
        default: break
        }
    }

    /// Whether the query asks for anything a show's summary doesn't say, such as its themes or how long its episodes run.
    var needsTMDB: Bool {
        !(keywordGroups.isEmpty && excludedKeywordIDs.isEmpty && providerIDs.isEmpty)
            || longestEpisode != nil || endedOnly || miniseriesOnly
    }

    /// Whether a show fits as far as its summary says.
    func allows(_ show: TmdbShowSummary) -> Bool {
        let genres = Set(show.genreIDs ?? [])
        guard Set(genreIDs).isSubset(of: genres), genres.isDisjoint(with: excludedGenreIDs) else { return false }
        if let originCountry, !(show.originCountry ?? []).contains(originCountry) { return false }
        if let originalLanguage, show.originalLanguage != originalLanguage { return false }
        if let minimumScore, show.voteAverage < minimumScore { return false }
        guard firstYear != nil || lastYear != nil else { return true }
        guard let began = show.firstYear else { return false }
        return began >= firstYear ?? .min && began <= lastYear ?? .max
    }
}

nonisolated enum WordsConstants {
    /// Enough recommendations to fill a phone's screen without topping them up.
    static let enoughSimilar = 9
    static let sharedGenres = 2
    static let mostKeywords = 20
    static let plural = "s"
    static let shortestPlural = 3
    /// Fewer words than this are a name, so Apple Intelligence isn't asked about them.
    static let fewestWordsToAsk = 2
    static let titleShelf = 10
    static let thinkingPauseMilliseconds = 450
}
