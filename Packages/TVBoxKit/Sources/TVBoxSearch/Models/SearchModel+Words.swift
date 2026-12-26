import Foundation
import TVBoxData

/// Everything one search found: titles, people, and what the words asked for.
nonisolated struct SearchFindings: Sendable {
    let titles: Result<[TmdbShowSummary], any Error>
    var understood: UnderstoodSearch?
    /// Words nobody has placed yet, worth asking Apple Intelligence about.
    var isUnfinished = false
    var reading = PhraseReading()
    /// People whose names start with the words, for the shelf of faces.
    var people: [TmdbPerson] = []
    /// The title a misspelt search was taken to mean.
    var corrected: String?
}

extension SearchModel {
    /// Shows whose name holds the words, ignoring case, accents, and punctuation.
    static func titles(in shows: [TmdbShowSummary], holding words: String) -> [TmdbShowSummary] {
        let wanted = SearchVocabulary.key(words)
        guard !wanted.isEmpty else { return [] }
        return shows.filter { SearchVocabulary.key($0.name).contains(wanted) }
    }

    /// Whether a title is what was typed: it holds the words, or, once someone is named, is exactly them.
    private static func isTitle(_ query: String, among shows: [TmdbShowSummary], exactly: Bool) -> Bool {
        let wanted = SearchVocabulary.key(query)
        guard exactly else {
            return shows.contains { show in
                let name = SearchVocabulary.key(show.name)
                return name.contains(wanted) || Likeness.share(of: name, and: wanted) >= PeopleConstants.sameName
            }
        }
        return shows.contains { SearchVocabulary.key($0.name) == wanted }
    }

    var finder: WordsFinder {
        WordsFinder(tmdb: services.tmdb, providers: providers, region: services.region, year: Self.currentYear)
    }

    var peopleFinder: PeopleFinder { PeopleFinder(tmdb: services.tmdb) }

    private static var currentYear: Int {
        Calendar.localGregorian.component(.year, from: .now)
    }

    private func read(_ query: String, people: [String: TmdbPerson] = [:]) -> PhraseReading {
        PhraseReader(genres: genres, services: providers.map(\.providerName), year: Self.currentYear, people: people).read(query)
    }

    /// Looks for titles and reads the words at once, so a search that asks for something lands with its answer in one go.
    func findings(for query: String) async -> SearchFindings {
        async let titled = titles(for: query)
        async let faces = peopleFinder.matching(query)
        await loadFacets()
        var reading = await readingWithPeople(query)
        if reading.isComplete, !reading.isEmpty, !reading.namesSomeone {
            let answer = await answer(reading.terms, to: reading)
            return SearchFindings(titles: await titled, understood: answer)
        }
        let titles = await titled
        guard case .success(let shows) = titles, !Self.isTitle(query, among: shows, exactly: reading.namesSomeone) else {
            return SearchFindings(titles: titles, people: await faces)
        }
        // "Good shows to watch" names nothing to narrow by, so it gets what's popular.
        if reading.isComplete { return SearchFindings(titles: titles, understood: await answer(reading.terms, to: reading)) }
        guard reading.mayMeanMore || (shows.isEmpty && !reading.leftovers.isEmpty) else {
            return SearchFindings(titles: titles, people: await faces)
        }
        if !reading.mayMeanMore, let close = await closestTitles(to: query) {
            return SearchFindings(titles: .success(close.shows), people: await faces, corrected: close.name)
        }
        let misspelt = reading.namesSomeone ? [:] : await peopleFinder.closest(to: reading.nameGuesses)
        if !misspelt.isEmpty { reading = rereading(query, after: reading, naming: misspelt) }
        if reading.isComplete { return SearchFindings(titles: titles, understood: await answer(reading.terms, to: reading)) }
        return await finish(reading, titles: titles, faces: await faces)
    }

    /// Looks up what the leftover words are about and answers with that.
    private func finish(
        _ reading: PhraseReading, titles: Result<[TmdbShowSummary], any Error>, faces: [TmdbPerson]
    ) async -> SearchFindings {
        let themes = await finder.themes(in: reading.leftovers)
        let terms = reading.terms.adding(themes.found)
        var answer = terms.isEmpty ? nil : await answer(terms, to: reading, unplaced: themes.unknown)
        // A story nothing comes near says so plainly, rather than as a row of its own words.
        if answer?.isNearest == true, answer?.shows.isEmpty == true { answer = nil }
        let isUnfinished = !themes.unknown.isEmpty || themes.isPieced || answer?.shows.isEmpty != false
        return SearchFindings(titles: titles, understood: answer, isUnfinished: isUnfinished, reading: reading, people: faces)
    }

    /// Reads the words with whoever they name: the well known first, else anyone whose exact name isn't also a theme.
    private func readingWithPeople(_ query: String) async -> PhraseReading {
        var reading = read(query)
        if let show = reading.makersOf {
            let makers = await finder.makers(of: show)
            reading.terms += makers
            if makers.isEmpty { reading.leftovers.append(show) }
        }
        guard !reading.nameGuesses.isEmpty else { return reading }
        let found = await peopleFinder.people(for: reading.nameGuesses)
        var people = found.sure
        if people.isEmpty {
            for (phrase, person) in found.unsure where await finder.keywords(for: phrase).isEmpty { people[phrase] = person }
        }
        return people.isEmpty ? reading : rereading(query, after: reading, naming: people)
    }

    /// The same words read again knowing who some of them name, keeping a show's makers found the first time.
    private func rereading(_ query: String, after first: PhraseReading, naming people: [String: TmdbPerson]) -> PhraseReading {
        var reading = read(query, people: people)
        reading.terms = first.terms.filter(\.isPerson) + reading.terms
        return reading
    }

    /// The titles nearest a search that found none, looked for by the parts of it most likely spelled right.
    private func closestTitles(to query: String) async -> (name: String, shows: [TmdbShowSummary])? {
        let words = query.split(whereSeparator: \.isWhitespace).map(String.init)
        guard let last = words.last, query.count >= PhraseConstants.shortestTypo else { return nil }
        let start = last.prefix(max(PhraseConstants.shortestStart, Int(Double(last.count) * WordsConstants.trustedShare)))
        let tries = [
            (words.dropLast() + [String(start)]).joined(separator: " "),
            words.dropFirst().joined(separator: " "),
            words.dropLast().joined(separator: " ")
        ].filter { !$0.isEmpty }
        let tmdb = services.tmdb
        let found = await boundedResults(for: Array(Set(tries))) { words in try? await tmdb.searchShows(query: words) }
        let wanted = SearchVocabulary.key(query)
        var likeness: [Int: Double] = [:]
        var shows: [TmdbShowSummary] = []
        for show in tries.flatMap({ found[$0] ?? [] }) where likeness[show.id] == nil {
            likeness[show.id] = Likeness.share(of: SearchVocabulary.key(show.name), and: wanted)
            if likeness[show.id] ?? 0 >= PeopleConstants.sameName { shows.append(show) }
        }
        shows.sort { likeness[$0.id] ?? 0 > likeness[$1.id] ?? 0 }
        return shows.first.map { (name: $0.name, shows: shows) }
    }

    private func titles(for query: String) async -> Result<[TmdbShowSummary], any Error> {
        do { return .success(try await services.tmdb.searchShows(query: query)) } catch { return .failure(error) }
    }

    /// The shows for the terms; when TMDB can't be asked, the search goes on by title alone.
    func answer(
        _ terms: [SearchTerm], to reading: PhraseReading, unplaced: [String] = [], usedIntelligence: Bool = false
    ) async -> UnderstoodSearch? {
        guard let found = try? await finder.shows(for: terms) else { return nil }
        return UnderstoodSearch(
            terms: terms, shows: found.shows, roles: found.roles, letGo: found.letGo, isNearest: found.isNearest,
            unplaced: unplaced, usedIntelligence: usedIntelligence, asksForFilms: reading.asksForFilms
        )
    }

    /// Takes one thing off what was understood and searches again; with nothing left, the titles are all there is.
    public func remove(_ term: SearchTerm) async {
        guard resultsPhase == .loaded, let current = understood else { return }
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
            let found = try await finder.shows(for: left)
            guard search == searches else { return }
            understood?.shows = found.shows
            understood?.roles = found.roles
            understood?.letGo = found.letGo
            understood?.isNearest = found.isNearest
            understood?.guesses = []
        } catch where DataError.isCancellation(error) {
            return
        } catch {
            guard search == searches else { return }
            answered = nil
            errorMessage = DataError.message(for: error)
            resultsPhase = .failed
        }
    }
}
