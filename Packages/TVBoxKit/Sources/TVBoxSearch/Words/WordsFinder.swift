import Foundation
import TVBoxData

/// The shows a search came to, what the person named did on each, and what was let go when nothing fit it all.
nonisolated struct FoundShows: Sendable {
    var shows: [TmdbShowSummary] = []
    var roles: [Int: ShowRole] = [:]
    var letGo: [SearchTerm] = []
    /// Whether these only share some of what was asked, as when a story was told.
    var isNearest = false
}

/// What leftover words turned out to be about, and the ones that meant nothing.
nonisolated struct ReadThemes: Sendable {
    var found: [SearchTerm] = []
    var unknown: [String] = []
    /// Whether a run of words only made sense in pieces, which is worth a second opinion.
    var isPieced = false
}

/// Turns terms into TMDB's filters and shows, looking up the keyword behind each theme.
nonisolated struct WordsFinder: Sendable {
    let tmdb: any TmdbService
    let providers: [TmdbProviderListItem]
    let region: String
    let year: Int

    /// What leftover words are about, by TMDB's keywords: a run whole when TMDB knows it, else the parts of it that it knows.
    func themes(in leftovers: [String]) async -> ReadThemes {
        var read = ReadThemes()
        for run in leftovers {
            if await !keywords(for: run).isEmpty {
                read.found.append(.theme(run))
                continue
            }
            let words = run.split(separator: " ").map(String.init)
            guard words.count > 1 else {
                read.unknown.append(run)
                continue
            }
            read.isPieced = true
            var missed: [String] = []
            var place = 0
            while place < words.count {
                let pair = words[place...].prefix(PhraseConstants.pair)
                if pair.count == PhraseConstants.pair, await !keywords(for: pair.joined(separator: " ")).isEmpty {
                    read.found.append(.theme(pair.joined(separator: " ")))
                    place += PhraseConstants.pair
                } else if SearchVocabulary.plain.contains(words[place]) {
                    place += 1
                } else {
                    let word = words[place]
                    let isTelling = word.count >= WordsConstants.shortestTheme
                    if isTelling, await !keywords(for: word).isEmpty { read.found.append(.theme(word)) } else { missed.append(word) }
                    place += 1
                }
            }
            if !missed.isEmpty { read.unknown.append(missed.joined(separator: " ")) }
        }
        return read
    }

    /// The people TMDB credits with creating a show.
    func makers(of show: String) async -> [SearchTerm] {
        guard let found = try? await tmdb.searchShows(query: show).first,
              let facts = try? await tmdb.showFacts(id: found.id) else { return [] }
        return facts.creators.prefix(PeopleConstants.mostCreators).map { maker in
            .person(TmdbPerson(id: maker.id, name: maker.name, profilePath: maker.profilePath, department: PeopleConstants.maker))
        }
    }

    /// The shows that fit every term; when none does, the ones left by letting go of as few as possible, the least telling first.
    func shows(for terms: [SearchTerm]) async throws -> FoundShows {
        let themes = terms.filter(\.isTheme)
        if themes.count >= WordsConstants.themesInAStory {
            return await nearest(to: themes, among: terms.filter { !$0.isTheme })
        }
        let exact = try await matches(for: terms)
        let loose = terms.filter { $0.importance != nil }.sorted { $0.importance ?? 0 < $1.importance ?? 0 }
        guard exact.shows.isEmpty, terms.count > 1 else { return exact }
        let ways = loose.map { [$0] } + loose.indices.dropFirst().map { Array(loose[...$0]) }
        for letGo in ways where letGo.count < terms.count && letGo.count <= WordsConstants.mostLetGo {
            var close = try await matches(for: terms.filter { !letGo.contains($0) })
            guard !close.shows.isEmpty else { continue }
            close.letGo = letGo
            return close
        }
        return exact
    }

    /// For a story told in many words, which no show has all of: the shows sharing the most of its themes, the rarest telling most.
    private func nearest(to themes: [SearchTerm], among others: [SearchTerm]) async -> FoundShows {
        let lists = await boundedResults(for: themes) { theme in try? await matches(for: others + [theme]).shows }
        var scores: [Int: Double] = [:]
        var themesOf: [Int: Set<SearchTerm>] = [:]
        var shows: [TmdbShowSummary] = []
        for theme in themes {
            let list = lists[theme] ?? []
            let isPhrase = theme.title.contains(" ")
            let telling = (isPhrase ? WordsConstants.phraseWeight : 1) + 1 / Double(max(list.count, 1))
            for show in list {
                if scores[show.id] == nil { shows.append(show) }
                scores[show.id, default: 0] += telling
                themesOf[show.id, default: []].insert(theme)
            }
        }
        // One everyday word in common is a coincidence.
        let close = shows.filter { scores[$0.id] ?? 0 > WordsConstants.phraseWeight }
        let best = close.enumerated().sorted { one, other in
            let (mine, theirs) = (scores[one.element.id] ?? 0, scores[other.element.id] ?? 0)
            return mine == theirs ? one.offset < other.offset : mine > theirs
        }.prefix(WordsConstants.mostNearest).map(\.element)
        let used = best.reduce(into: Set<SearchTerm>()) { $0.formUnion(themesOf[$1.id] ?? []) }
        return FoundShows(shows: best, letGo: themes.filter { !used.contains($0) }, isNearest: true)
    }

    private func matches(for terms: [SearchTerm]) async throws -> FoundShows {
        guard let query = await query(for: terms) else { return FoundShows() }
        let people = terms.compactMap { if case let .person(person) = $0 { person } else { nil } }
        if !people.isEmpty { return try await shows(with: people, matching: query) }
        guard let like = terms.compactMap({ if case let .like(name) = $0 { name } else { nil } }).first else {
            return FoundShows(shows: try await discover(query))
        }
        guard let model = try await tmdb.searchShows(query: like).first else { return FoundShows() }
        return FoundShows(shows: try await similar(to: model, matching: query))
    }

    /// The shows everyone named was in or made, best known first, with what the first of them did on each.
    private func shows(with people: [TmdbPerson], matching query: ShowQuery) async throws -> FoundShows {
        var credits: [PersonShows] = []
        for person in people {
            credits.append(PersonShows(try await tmdb.tvCredits(personID: person.id), of: person))
        }
        guard let first = credits.first else { return FoundShows() }
        let others = credits.dropFirst().map { Set($0.shows.map(\.id)) }
        let shared = first.shows.filter { show in others.allSatisfy { $0.contains(show.id) } && query.allows(show) }
        return FoundShows(shows: await checked(shared, against: query), roles: first.roles)
    }

    /// The shows whose themes, services, and length fit too, asked of TMDB one by one; as they are when the query needs none of that.
    private func checked(_ shows: [TmdbShowSummary], against query: ShowQuery) async -> [TmdbShowSummary] {
        guard query.needsTMDB else { return shows }
        let tmdb = tmdb
        let asked = Array(shows.prefix(PeopleConstants.factChecks))
        let fits = await boundedResults(for: asked.map(\.id)) { id in
            (try? await tmdb.showFacts(id: id)).map(query.allows)
        }
        return asked.filter { fits[$0.id] == true }
    }

    /// Shows plenty of people have rated first, since a list by popularity alone leads with daily soaps; the rest only when those are few.
    private func discover(_ asked: ShowQuery) async throws -> [TmdbShowSummary] {
        guard asked.fewestVotes == ShowQuery.usualVotes else { return try await everyShow(for: asked) }
        var query = asked
        query.fewestVotes = WordsConstants.votesWhenKnown
        let known = try await everyShow(for: query)
        guard known.count < WordsConstants.enoughSimilar else { return known }
        let ids = Set(known.map(\.id))
        return known + (try await everyShow(for: asked)).filter { !ids.contains($0.id) }
    }

    /// TMDB's shows for a query; with several themes, each is asked for by itself, since TMDB can't take every tag for more than one.
    private func everyShow(for asked: ShowQuery) async throws -> [TmdbShowSummary] {
        var query = asked
        // Nightly talk and news top every popular list, and hardly anyone means them without saying so.
        let talk = PeopleConstants.talkGenres
        if talk.isDisjoint(with: query.genreIDs) { query.excludedGenreIDs += talk.sorted() }
        guard query.keywordGroups.count > 1 else { return try await tmdb.discoverShows(matching: query) }
        var shared = try await tmdb.discoverShows(matching: query)
        var ids: Set<Int>?
        var themed: [TmdbShowSummary] = []
        for group in query.keywordGroups {
            var one = query
            one.keywordGroups = [group]
            themed = try await tmdb.discoverShows(matching: one)
            ids = ids?.intersection(themed.map(\.id)) ?? Set(themed.map(\.id))
        }
        let known = Set(shared.map(\.id))
        shared += themed.filter { ids?.contains($0.id) == true && !known.contains($0.id) }
        return shared
    }

    /// Recommendations that fit the query, topped up with shows of the same genres that TMDB says fit.
    private func similar(to model: TmdbShowSummary, matching query: ShowQuery) async throws -> [TmdbShowSummary] {
        let recommended = await checked(try await tmdb.recommendations(showID: model.id).filter(query.allows), against: query)
        if recommended.count >= WordsConstants.enoughSimilar { return recommended }
        var wider = query
        if wider.genreIDs.isEmpty { wider.genreIDs = Array((model.genreIDs ?? []).prefix(WordsConstants.sharedGenres)) }
        let known = Set(recommended.map(\.id) + [model.id])
        return recommended + (try await discover(wider)).filter { !known.contains($0.id) }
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
        guard let names = SearchVocabulary.otherNames[words] else { return await keywords(named: words) }
        var ids: [Int] = []
        for name in names { ids += await keywords(named: name).filter { !ids.contains($0) } }
        return ids
    }

    private func keywords(named words: String) async -> [Int] {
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
    static let votesWhenKnown = 200
    static let sharedGenres = 2
    static let mostKeywords = 20
    static let plural = "s"
    static let shortestPlural = 3
    /// Shorter words by themselves say too little to be what a show is about.
    static let shortestTheme = 4
    static let mostGuessedShows = 8
    /// This many themes at once is a story being told rather than a list of wishes.
    static let themesInAStory = 3
    /// Letting go of more than this leaves shows nobody asked for.
    static let mostLetGo = 2
    static let phraseWeight = 2.0
    static let mostNearest = 12
    /// How much of a misspelt word is searched for, since its start is usually right.
    static let trustedShare = 0.6
    /// Fewer words than this are a name, so Apple Intelligence isn't asked about them.
    static let fewestWordsToAsk = 2
    static let titleShelf = 10
    static let thinkingPauseMilliseconds = 450
}
