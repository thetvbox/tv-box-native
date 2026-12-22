import Foundation
import TVBoxData

/// Everything one search found: titles, and what the words asked for.
nonisolated struct SearchFindings: Sendable {
    let titles: Result<[TmdbShowSummary], any Error>
    var understood: UnderstoodSearch?
    /// Words nobody has placed yet, worth asking Apple Intelligence about.
    var isUnfinished = false
    var reading = PhraseReading()
}

extension SearchModel {
    /// Shows whose name holds the words, ignoring case, accents, and punctuation.
    static func titles(in shows: [TmdbShowSummary], holding words: String) -> [TmdbShowSummary] {
        let wanted = SearchVocabulary.key(words)
        guard !wanted.isEmpty else { return [] }
        return shows.filter { SearchVocabulary.key($0.name).contains(wanted) }
    }

    private var finder: WordsFinder {
        WordsFinder(tmdb: services.tmdb, providers: providers, region: services.region, year: Self.currentYear)
    }

    private static var currentYear: Int {
        Calendar.current.component(.year, from: .now)
    }

    /// Looks for titles and reads the words at once, so a search that asks for something lands with its answer in one go.
    func findings(for query: String) async -> SearchFindings {
        async let titled = titles(for: query)
        await loadFacets()
        let reading = PhraseReader(genres: genres, services: providers.map(\.providerName), year: Self.currentYear).read(query)
        if reading.isComplete, !reading.isEmpty {
            let answer = await answer(reading.terms, to: reading)
            return SearchFindings(titles: await titled, understood: answer)
        }
        let titles = await titled
        guard case .success(let shows) = titles, Self.titles(in: shows, holding: query).isEmpty else {
            return SearchFindings(titles: titles)
        }
        // "Good shows to watch" names nothing to narrow by, so it gets what's popular.
        if reading.isComplete { return SearchFindings(titles: titles, understood: await answer([], to: reading)) }
        guard reading.mayMeanMore || (shows.isEmpty && !reading.leftovers.isEmpty) else {
            return SearchFindings(titles: titles)
        }
        let (themes, unknown) = await finder.themes(in: reading.leftovers)
        let terms = reading.terms.adding(themes)
        let answer = terms.isEmpty ? nil : await answer(terms, to: reading, unplaced: unknown)
        return SearchFindings(titles: titles, understood: answer, isUnfinished: !unknown.isEmpty, reading: reading)
    }

    private func titles(for query: String) async -> Result<[TmdbShowSummary], any Error> {
        do { return .success(try await services.tmdb.searchShows(query: query)) } catch { return .failure(error) }
    }

    /// The shows for the terms; when TMDB can't be asked, the search goes on by title alone.
    private func answer(
        _ terms: [SearchTerm], to reading: PhraseReading, unplaced: [String] = [], usedIntelligence: Bool = false
    ) async -> UnderstoodSearch? {
        guard let shows = try? await finder.shows(for: terms) else { return nil }
        return UnderstoodSearch(
            terms: terms, shows: shows, unplaced: unplaced, usedIntelligence: usedIntelligence, asksForFilms: reading.asksForFilms
        )
    }

    /// Asks Apple Intelligence about words nothing else could place, once typing has really stopped, and keeps what finds shows.
    func thinkFurther(about query: String, after found: SearchFindings, search: Int) async {
        let words = query.split(whereSeparator: \.isWhitespace)
        guard let interpreter, found.isUnfinished, words.count >= WordsConstants.fewestWordsToAsk else { return }
        isThinking = true
        defer { if search == searches { isThinking = false } }
        do { try await sleep(.milliseconds(WordsConstants.thinkingPauseMilliseconds)) } catch { return }
        guard search == searches else { return }
        var guesses = await interpreter.terms(for: query, genres: genres).filter { Self.isBelievable($0, in: query) }
        let (_, unknown) = await finder.themes(in: guesses.compactMap { if case let .theme(name) = $0 { name } else { nil } })
        guesses.removeAll { if case let .theme(name) = $0 { unknown.contains(name) } else { false } }
        guard search == searches, !guesses.isEmpty else { return }
        let terms = found.reading.terms.adding(found.understood?.terms ?? []).adding(guesses)
        guard let answer = await answer(terms, to: found.reading, usedIntelligence: true), search == searches else { return }
        guard !answer.shows.isEmpty || found.understood?.shows.isEmpty != false else { return }
        understood = answer
    }

    /// A show named as the model has to be in the words; the model sometimes offers one of its own.
    private static func isBelievable(_ term: SearchTerm, in query: String) -> Bool {
        guard case let .like(name) = term else { return true }
        let named = SearchVocabulary.key(name)
        return !named.isEmpty && SearchVocabulary.key(query).contains(named)
    }

    /// Takes one thing off what was understood and searches again; with nothing left, the titles are all there is.
    public func remove(_ term: SearchTerm) async {
        guard let current = understood else { return }
        let left = current.terms.filter { $0 != term }
        searches += 1
        let search = searches
        isThinking = false
        guard !left.isEmpty else {
            understood = nil
            titleMatches = []
            return
        }
        understood?.terms = left
        do {
            let shows = try await finder.shows(for: left)
            guard search == searches else { return }
            understood?.shows = shows
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            guard search == searches else { return }
            errorMessage = DataError.message(for: error)
            resultsPhase = .failed
        }
    }
}
