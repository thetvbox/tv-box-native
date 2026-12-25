import Foundation
import TVBoxData

extension SearchModel {
    /// Asks Apple Intelligence about words nothing else could place, once typing has really stopped, and keeps what checks out on TMDB.
    func thinkFurther(about query: String, after found: SearchFindings, search: Int) async {
        let words = query.split(whereSeparator: \.isWhitespace)
        guard let interpreter, found.isUnfinished, words.count >= WordsConstants.fewestWordsToAsk else { return }
        isThinking = true
        defer { if search == searches { isThinking = false } }
        do { try await sleep(.milliseconds(WordsConstants.thinkingPauseMilliseconds)) } catch { return }
        guard search == searches else { return }
        if let person = await personMeant(in: found.reading, by: interpreter), search == searches {
            if let answer = await answer(found.reading.terms.adding([person]), to: found.reading, usedIntelligence: true),
               search == searches { understood = answer }
            return
        }
        let guess = await interpreter.guess(at: query, genres: genres)
        async let described = shows(named: guess.shows, fitting: query)
        let guesses = await checked(guess, for: query)
        let shows = await described
        guard search == searches, !(guesses.isEmpty && shows.isEmpty) else { return }
        // Words that turn out to name someone, or to tell a show's story, were never themes, whatever was made of them before.
        let people = guesses.filter(\.isPerson)
        let pieces = shows.isEmpty && people.isEmpty ? found.understood?.terms ?? [] : []
        // Genres are only guessed at when the words gave nothing to go by, since each one more leaves fewer shows.
        let hasSubject = found.reading.terms.contains { $0.isTheme || $0.isGenre }
        let filters = hasSubject ? guesses.filter { !$0.isGenre } : guesses
        let terms = found.reading.terms.adding(pieces).adding(people.isEmpty ? filters : people)
        guard var answer = await worked(out: terms, for: found.reading), search == searches else { return }
        answer.guesses = shows
        // Shows that only come close say less than the ones the words describe.
        if !shows.isEmpty, answer.isNearest || !answer.letGo.isEmpty { (answer.terms, answer.shows, answer.letGo) = ([], [], []) }
        // A guess that only finds something once part of it is let go is no better than what was already found.
        let isBetter = !shows.isEmpty || (answer.letGo.isEmpty && !answer.shows.isEmpty) || found.understood?.shows.isEmpty != false
        guard isBetter else { return }
        understood = answer
    }

    /// Whoever a few leftover words name with typos in them, asked by itself since it's quick and often all there is to it.
    private func personMeant(in reading: PhraseReading, by interpreter: any SearchInterpreter) async -> SearchTerm? {
        guard !reading.namesSomeone, let typed = reading.nameGuesses.first(where: { $0.words > 1 }),
              reading.leftovers == [typed.phrase], let name = await interpreter.person(misspelledAs: typed.name) else { return nil }
        return await person(named: name, in: typed.name).map(SearchTerm.person)
    }

    /// Someone well known by a name the search comes close to; one word was already looked up, so here it's only one taken for a name.
    private func person(named name: String, in query: String) async -> TmdbPerson? {
        let phrase = SearchVocabulary.key(name)
        let asked = NameGuess(phrase: phrase, name: phrase, words: phrase.split(separator: " ").count)
        guard asked.words > 1, Self.isNamed(name, in: query) else { return nil }
        if let exact = await peopleFinder.people(for: [asked]).sure[phrase] { return exact }
        return await peopleFinder.closest(to: [asked])[phrase]
    }

    private func worked(out terms: [SearchTerm], for reading: PhraseReading) async -> UnderstoodSearch? {
        guard !terms.isEmpty else {
            return UnderstoodSearch(terms: [], shows: [], unplaced: [], usedIntelligence: true, asksForFilms: reading.asksForFilms)
        }
        return await answer(terms, to: reading, usedIntelligence: true)
    }

    /// What holds up of a guess: a theme TMDB has and the words could mean, a show they name, and someone real they come close to.
    private func checked(_ guess: SearchGuess, for query: String) async -> [SearchTerm] {
        var people: [SearchTerm] = []
        for name in guess.people {
            if let person = await person(named: name, in: query) { people.append(.person(person)) }
        }
        var terms: [SearchTerm] = []
        for term in guess.terms {
            switch term {
            case let .theme(name):
                let isFair = SearchVocabulary.isTheme(name) || Self.isNamed(name, in: query)
                if isFair, await !finder.keywords(for: name).isEmpty { terms.append(term) }
            case let .like(name):
                let named = SearchVocabulary.key(name)
                if !named.isEmpty, SearchVocabulary.key(query).contains(named) { terms.append(term) }
            default:
                terms.append(term)
            }
        }
        return people + terms
    }

    /// The model sometimes offers someone nobody mentioned; a name has to share a word with the search, give or take a typo.
    private static func isNamed(_ name: String, in query: String) -> Bool {
        let typed = SearchVocabulary.key(query).split(separator: " ").map(String.init)
        return SearchVocabulary.key(name).split(separator: " ").contains { word in
            typed.contains { Likeness.share(of: $0, and: String(word)) >= PeopleConstants.sameName }
        }
    }

    /// The shows by exactly these names whose story shares the search's words, the closest first; the rest are made up or far off.
    private func shows(named names: [String], fitting query: String) async -> [TmdbShowSummary] {
        let names = Array(names.prefix(WordsConstants.mostGuessedShows))
        let tmdb = services.tmdb
        let told = Story(query)
        let found = await boundedResults(for: names) { name -> (show: TmdbShowSummary, share: Int)? in
            let shows = try? await tmdb.searchShows(query: name)
            guard let show = shows?.first(where: { SearchVocabulary.key($0.name) == SearchVocabulary.key(name) }),
                  let facts = try? await tmdb.showFacts(id: show.id) else { return nil }
            return (show, told.shared(with: facts.story))
        }
        var seen = Set<Int>()
        let fitting = names.compactMap { found[$0] }.filter { $0.share >= told.enough && seen.insert($0.show.id).inserted }
        return fitting.sorted { $0.share > $1.share }.map(\.show)
    }
}
