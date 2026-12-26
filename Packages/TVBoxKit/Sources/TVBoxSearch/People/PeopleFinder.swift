import Foundation
import TVBoxData

/// A few words together in a search that could be someone's name.
nonisolated struct NameGuess: Hashable, Sendable {
    /// The words as the reader keeps them, to find them in the search again.
    let phrase: String
    /// The words to look up, without a possessive ending.
    let name: String
    let words: Int
}

/// Finds the people a search names, forgiving a middle initial or a typo.
nonisolated struct PeopleFinder: Sendable {
    let tmdb: any TmdbService

    /// Everyone named, by the words that name them: the well known for certain, and others who only fit by their exact name.
    func people(for guesses: [NameGuess]) async -> (sure: [String: TmdbPerson], unsure: [String: TmdbPerson]) {
        let tmdb = tmdb
        let lists = await boundedResults(for: guesses) { guess in try? await tmdb.people(named: guess.name) }
        var sure: [String: TmdbPerson] = [:]
        var unsure: [String: TmdbPerson] = [:]
        for guess in guesses {
            guard let list = lists[guess] else { continue }
            let exact = list.filter { Self.squashed($0.name) == Self.squashed(guess.name) }
            let close = guess.words > 1 ? list.filter { Self.isClose($0.name, to: guess.name) } : []
            if let known = (exact + close).first(where: \.isWellKnown) {
                sure[guess.phrase] = known
            } else if let person = guess.words > 1 ? exact.first : list.first(where: { Self.isSurname(guess.name, of: $0) }) {
                unsure[guess.phrase] = person
            }
        }
        return (sure, unsure)
    }

    /// The well-known person a misspelt name comes closest to, found by looking each of its words up alone.
    func closest(to guesses: [NameGuess]) async -> [String: TmdbPerson] {
        let tmdb = tmdb
        let names = guesses.filter { $0.words > 1 }
        let words = Set(names.flatMap { $0.name.split(separator: " ").map(String.init) })
        let lists = await boundedResults(for: Array(words)) { word in try? await tmdb.people(named: word) }
        let known = lists.values.flatMap(\.self).filter(\.isWellKnown)
        return names.reduce(into: [:]) { found, guess in
            let nearest = known.max { Self.likeness($0.name, guess.name) < Self.likeness($1.name, guess.name) }
            if let nearest, Self.isClose(nearest.name, to: guess.name) { found[guess.phrase] = nearest }
        }
    }

    /// Well-known people whose names start with the words typed so far, for the shelf of faces.
    func matching(_ query: String) async -> [TmdbPerson] {
        let words = SearchVocabulary.key(query).split(separator: " ")
        guard query.count >= PeopleConstants.shortestShelfSearch, words.count <= PeopleConstants.longestShelfSearch,
              let list = try? await tmdb.people(named: query) else { return [] }
        let fitting = list.filter { person in
            let names = SearchVocabulary.key(person.name).split(separator: " ")
            return person.isWellKnown && person.profilePath != nil && words.allSatisfy { word in names.contains { $0.hasPrefix(word) } }
        }
        return Array(fitting.prefix(PeopleConstants.shelfLimit))
    }

    /// Whether one word is a well-known person's last name, as "Tarantino" is.
    private static func isSurname(_ word: String, of person: TmdbPerson) -> Bool {
        let names = SearchVocabulary.key(person.name).split(separator: " ")
        return person.isWellKnown && word.count >= PeopleConstants.shortestSurname && names.count > 1 && names.last.map(String.init) == word
    }

    /// Names read the same however their initials are spaced, as in "J.K." and "JK".
    private static func squashed(_ name: String) -> String {
        SearchVocabulary.key(name).replacing(" ", with: "")
    }

    private static func isClose(_ name: String, to other: String) -> Bool {
        likeness(name, other) >= PeopleConstants.sameName
    }

    private static func likeness(_ name: String, _ other: String) -> Double {
        Likeness.share(of: SearchVocabulary.key(name), and: SearchVocabulary.key(other))
    }
}

extension PhraseScan {
    /// Every short run of words that could be a name: it holds at least one word that meant nothing, and none that only fill in.
    nonisolated var nameGuesses: [NameGuess] {
        let missed = Set(left)
        let runs = Self.runs(of: keys.indices.filter { Self.couldBeNamed(keys[$0]) })
        var guesses: [NameGuess] = []
        for length in PeopleConstants.nameLengths {
            for run in runs where run.count >= length {
                for start in 0 ... run.count - length {
                    let words = Array(run[start ..< start + length])
                    if !missed.isDisjoint(with: words) { guesses.append(guess(words)) }
                }
            }
        }
        // One word is only a name when it's all there is, as in "Zendaya", never a piece of something longer.
        if left.count == 1 { guesses.append(guess(left)) }
        return Array(guesses.prefix(PeopleConstants.mostGuesses))
    }

    private nonisolated func guess(_ words: [Int]) -> NameGuess {
        let phrase = words.map { keys[$0] }.joined(separator: " ")
        let isPossessive = words.last.map { raw[$0].hasSuffix("'s") || raw[$0].hasSuffix("’s") } ?? false
        return NameGuess(phrase: phrase, name: isPossessive ? String(phrase.dropLast()) : phrase, words: words.count)
    }

    private nonisolated static func couldBeNamed(_ word: String) -> Bool {
        !SearchVocabulary.filler.contains(word) && !SearchVocabulary.negations.contains(word) && Int(word) == nil
    }
}
