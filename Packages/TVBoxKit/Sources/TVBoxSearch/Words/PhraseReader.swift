import Foundation
import TVBoxData

/// What the app itself understood from a search, instantly and on every device, and the words it couldn't place.
nonisolated struct PhraseReading: Equatable, Sendable {
    var terms: [SearchTerm] = []
    /// Runs of words that meant nothing to the vocabulary, such as "cold case".
    var leftovers: [String] = []
    /// Whether the words ask for something ("shows about…") rather than name it.
    var isAsking = false
    /// Whether the member asked for movies, which the app doesn't have.
    var asksForFilms = false
    /// Words that could be someone's name, to look up.
    var nameGuesses: [NameGuess] = []
    /// The show whose makers were asked for, as in "from the creator of Fleabag".
    var makersOf: String?

    /// Whether someone was named.
    var namesSomeone: Bool {
        terms.contains { if case .person = $0 { true } else { false } }
    }

    /// Every word was understood and there is something to search by.
    var isComplete: Bool { leftovers.isEmpty && hasSubject }

    /// Part of it reads like a request, so the rest is worth working out.
    var mayMeanMore: Bool { !leftovers.isEmpty && hasSubject }

    /// "New" or "best" alone starts many titles; it takes a genre, a place, or a word like "shows" to make a request.
    private var hasSubject: Bool {
        isAsking || terms.contains { term in
            switch term {
            case .years, .episodesUnder, .ended, .rated: false
            default: true
            }
        }
    }

    /// True when the words hold nothing to filter by, as in "good shows to watch".
    var isEmpty: Bool { terms.isEmpty }
}

/// Reads a search like "short British mysteries on Netflix" word by word against the vocabulary, TMDB's genres, and the region's services.
nonisolated struct PhraseReader: Sendable {
    let genres: [TmdbGenre]
    /// The region's services by the names people type for them.
    private let services: [String: String]
    private let year: Int
    /// People already found on TMDB, by the words in the search that name them.
    private let people: [String: TmdbPerson]

    init(genres: [TmdbGenre], services: [String], year: Int, people: [String: TmdbPerson] = [:]) {
        self.genres = genres
        self.people = people
        self.year = year
        self.services = services.reduce(into: [:]) { names, service in
            for name in [service, ServiceName.display(service), ServiceName.short(service)] {
                let key = SearchVocabulary.key(name)
                if names[key] == nil { names[key] = service }
            }
        }
    }

    func read(_ text: String) -> PhraseReading {
        var scan = Scan(words: text.split(whereSeparator: { $0.isWhitespace || $0 == "-" || $0 == "–" || $0 == "/" }).map(String.init))
        scan.takeMakers()
        scan.takeLike()
        while !scan.isDone { step(&scan) }
        let names = scan.nameGuesses
        secondLook(&scan)
        var reading = reading(from: scan)
        reading.nameGuesses = names
        return reading
    }

    /// Reads the longest phrase starting at the next word, else notes the word as one that wasn't understood.
    private func step(_ scan: inout Scan) {
        for length in stride(from: PhraseConstants.longestPhrase, through: 1, by: -1) {
            guard let phrase = scan.phrase(length) else { continue }
            if let terms = terms(for: phrase, after: scan.previous) {
                scan.take(length, as: terms)
                return
            }
        }
        let word = scan.word
        if scan.takeNumber(upTo: year + 1) { return }
        if SearchVocabulary.negations.contains(word) { scan.isNegated = true }
        if SearchVocabulary.filler.contains(word) || SearchVocabulary.negations.contains(word) {
            scan.skip()
        } else {
            scan.leave()
        }
    }

    /// The terms a phrase stands for; a genre TMDB doesn't list here isn't one.
    private func terms(for phrase: String, after previous: String?) -> [SearchTerm]? {
        if let person = people[phrase] { return [.person(person)] }
        if let service = service(named: phrase, after: previous) { return [.service(service)] }
        guard let meanings = SearchVocabulary.meanings(of: phrase) else { return nil }
        let terms = meanings.compactMap(term)
        return terms.count == meanings.count ? terms : nil
    }

    private func service(named phrase: String, after previous: String?) -> String? {
        let everyday = SearchVocabulary.servicesAfterOn[phrase]
        guard everyday == nil || previous == PhraseConstants.onWord else { return nil }
        if let service = services[phrase] { return service }
        return (everyday ?? SearchVocabulary.serviceNicknames[phrase]).flatMap { services[SearchVocabulary.key($0)] }
    }

    private func term(_ meaning: SearchVocabulary.Meaning) -> SearchTerm? {
        switch meaning {
        case let .genre(id): genres.first { $0.id == id }.map(SearchTerm.genre)
        case let .theme(name): .theme(name)
        case let .country(code): .country(code)
        case let .language(code): .language(code)
        case let .episodes(minutes): .episodesUnder(minutes)
        case .miniseries: .miniseries
        case .ended: .ended
        case .rated: .rated(PhraseConstants.bestScore)
        case let .years(when): years(when)
        }
    }

    private func years(_ when: SearchVocabulary.When) -> SearchTerm {
        switch when {
        case .recent: .years(from: year - 1, to: nil)
        case .thisYear: .years(from: year, to: year)
        case .lastYear: .years(from: year - 1, to: year - 1)
        case .classic: .years(from: nil, to: PhraseConstants.lastClassicYear)
        }
    }

    /// Forgives a slip of the thumb ("horor") and a last word still being typed ("horror mov"), once the rest reads like a request.
    private func secondLook(_ scan: inout Scan) {
        guard scan.isAsking || !scan.terms.isEmpty else { return }
        for index in scan.left {
            let word = scan.keys[index]
            if let known = PhraseReader.closest(to: word) {
                scan.settle(index, as: terms(for: known, after: nil) ?? [])
                if SearchVocabulary.films.contains(known) { scan.asksForFilms = true }
            } else if index == scan.keys.count - 1, word.count >= PhraseConstants.shortestStart, PhraseReader.starts(word) {
                scan.settle(index, as: [])
            }
        }
    }

    private func reading(from scan: Scan) -> PhraseReading {
        var terms = scan.terms
        // A decade or year named outright beats "old" or "new" beside it.
        if let years = scan.years {
            terms.removeAll { if case .years = $0 { true } else { false } }
            terms.append(years)
        }
        let excluded = terms.compactMap { if case let .without(term) = $0 { term } else { nil } }
        var seen = Set<SearchTerm>()
        terms = terms.filter { !excluded.contains($0) && seen.insert($0).inserted }
        return PhraseReading(
            terms: terms, leftovers: scan.leftovers, isAsking: scan.isAsking, asksForFilms: scan.asksForFilms, makersOf: scan.makersOf
        )
    }

    /// The known word one slip away from a longer word, or nil.
    private static func closest(to word: String) -> String? {
        guard word.count >= PhraseConstants.shortestTypo else { return nil }
        return knownWords.first { known in
            known.count >= PhraseConstants.shortestTypo && !PhraseConstants.neverMeant.contains(known) && word.isOneSlip(from: known)
        }
    }

    private static func starts(_ word: String) -> Bool {
        knownWords.contains { $0.hasPrefix(word) }
    }

    private static let knownWords = (Array(SearchVocabulary.meanings.keys) + Array(SearchVocabulary.filler)).sorted()
}

nonisolated enum PhraseConstants {
    static let longestPhrase = 4
    static let onWord = "on"
    static let bestScore = 8.0
    static let lastClassicYear = 1_999
    static let earliestYear = 1_940
    static let yearsInDecade = 10
    /// "90s" is three characters; "1990s" says its century itself.
    static let shortDecadeLength = 3
    static let thisCentury = 2_000
    static let yearsInCentury = 100
    static let pair = 2
    static let shortestTypo = 5
    static let shortestStart = 2
    /// Known words too close to other everyday ones to guess at, as "night" is to "light".
    static let neverMeant: Set<String> = ["light", "happy", "chill"]
    static let likeWord = "like"
    static let similarWords = ["similar", "to"]
    /// Words that end the name of a show after "like".
    static let endsLike: Set<String> = ["but", "except", "without", "only", "on"]
    static let makerWords: Set<String> = [
        "creator", "creators", "maker", "makers", "writer", "writers", "people", "team", "showrunner", "director", "directors"
    ]
    static let afterMaker: Set<String> = ["of", "behind"]
    static let sinceWords: Set<String> = ["since", "after"]
    static let beforeWords: Set<String> = ["before", "until"]
    static let minuteWords: Set<String> = ["minute", "minutes", "min", "mins"]
    static let firstNamedDecade = 1_950
    static let decadeNames = ["fifties", "sixties", "seventies", "eighties", "nineties"]
}
