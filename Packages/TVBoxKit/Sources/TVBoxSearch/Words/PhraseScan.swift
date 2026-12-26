import Foundation

/// A search's words as they're read one after another: what has been understood, and what is left.
nonisolated struct PhraseScan {
    /// The words as typed, for the name of a show.
    let raw: [String]
    let keys: [String]
    private(set) var terms: [SearchTerm] = []
    /// Where the words that weren't understood are.
    private(set) var left: [Int] = []
    /// The ones among them that came after "not" or "without".
    private var leftOut: Set<Int> = []
    private(set) var isAsking = false
    var asksForFilms = false
    /// Set by "not" or "without" until the next genre or theme, which is then one to leave out.
    var isNegated = false
    private var position = 0
    private let end: Int
    private var span: (from: Int?, to: Int?)?
    /// The show whose makers were asked for, as in "from the creator of Fleabag".
    private(set) var makersOf: String?

    init(words: [String]) {
        var raw: [String] = [], keys: [String] = []
        for word in words {
            let key = SearchVocabulary.key(word)
            if !key.isEmpty {
                raw.append(word)
                keys.append(key)
            } else if let last = raw.popLast() {
                // A lone "&" stays with the word before it, so a show's name keeps it.
                raw.append("\(last) \(word)")
            }
        }
        self.raw = raw
        self.keys = keys
        end = keys.count
    }

    var isDone: Bool { position >= end }

    var word: String { keys[position] }

    var previous: String? { position > 0 ? keys[position - 1] : nil }

    var years: SearchTerm? { span.map { .years(from: $0.from, to: $0.to) } }

    /// The runs of words not understood, joined where they stood side by side.
    var leftovers: [String] {
        Self.runs(of: left).map { run in run.map { keys[$0] }.joined(separator: " ") }
    }

    /// Places standing side by side, together.
    static func runs(of places: [Int]) -> [[Int]] {
        places.reduce(into: []) { runs, index in
            if let last = runs.last?.last, last == index - 1 { runs[runs.count - 1].append(index) } else { runs.append([index]) }
        }
    }

    /// The next `length` words as one phrase, or nil when there aren't that many.
    func phrase(_ length: Int) -> String? {
        guard position + length <= end else { return nil }
        return keys[position..<position + length].joined(separator: " ")
    }

    mutating func take(_ length: Int, as found: [SearchTerm]) {
        add(found)
        position += length
    }

    mutating func skip() {
        if SearchVocabulary.asking.contains(word) { isAsking = true }
        if SearchVocabulary.films.contains(word) { asksForFilms = true }
        position += 1
    }

    mutating func leave() {
        left.append(position)
        if isNegated { leftOut.insert(position) }
        isNegated = false
        position += 1
    }

    /// Takes a word left behind as understood after all.
    mutating func settle(_ index: Int, as found: [SearchTerm]) {
        left.removeAll { $0 == index }
        isNegated = leftOut.contains(index)
        add(found)
    }

    private mutating func add(_ found: [SearchTerm]) {
        guard !found.isEmpty else { return }
        terms += isNegated ? found.filter(\.canBeLeftOut).map(SearchTerm.without) : found
        isNegated = false
    }

    /// Takes "like Shōgun" or "similar to Shōgun" off the words, up to a "but" or the like, before anything else is read.
    mutating func takeLike() {
        guard let like = keys.indices.first(where: { startsLike(at: $0) }) else { return }
        let start = keys[like] == PhraseConstants.likeWord ? like + 1 : like + PhraseConstants.similarWords.count
        guard let (name, rest) = splitting(from: like, naming: start) else { return }
        let (makers, wasAsking) = (makersOf, isAsking)
        self = rest
        terms = [.like(name)]
        makersOf = makers
        isAsking = wasAsking
    }

    /// Takes "from the creator of Fleabag" or "the people behind Dark" off the words the same way.
    mutating func takeMakers() {
        guard let maker = keys.indices.first(where: { PhraseConstants.makerWords.contains(keys[$0]) }), maker + 1 < keys.count,
              PhraseConstants.afterMaker.contains(keys[maker + 1]),
              let (name, rest) = splitting(from: maker, naming: maker + PhraseConstants.pair) else { return }
        self = rest
        makersOf = name
        isAsking = true
    }

    /// The name that starts at a word and runs up to a "but" or the like, and the words around it.
    private func splitting(from first: Int, naming start: Int) -> (name: String, rest: PhraseScan)? {
        guard start < keys.count else { return nil }
        let stop = keys[start...].firstIndex { PhraseConstants.endsLike.contains($0) } ?? keys.count
        guard start < stop else { return nil }
        let name = raw[start..<stop].joined(separator: " ").trimmingCharacters(in: .punctuationCharacters)
        return (name, PhraseScan(words: Array(raw[..<first]) + Array(raw[stop...])))
    }

    private func startsLike(at index: Int) -> Bool {
        if keys[index] == PhraseConstants.likeWord { return true }
        return keys[index...].starts(with: PhraseConstants.similarWords)
    }

    /// Reads a year, a decade, or a length in minutes at the next word; false when it isn't one.
    mutating func takeNumber(upTo latest: Int) -> Bool {
        if let decade = decade(word, latest: latest) {
            mark(from: decade, to: decade + PhraseConstants.yearsInDecade - 1)
        } else if let minutes = Int(word), position + 1 < end, PhraseConstants.minuteWords.contains(keys[position + 1]) {
            terms.append(.episodesUnder(minutes))
            position += 1
        } else if let year = Int(word), (PhraseConstants.earliestYear...latest).contains(year) {
            markYear(year)
        } else {
            return false
        }
        position += 1
        return true
    }

    private mutating func markYear(_ year: Int) {
        if let previous, PhraseConstants.sinceWords.contains(previous) {
            mark(from: year, to: nil)
        } else if let previous, PhraseConstants.beforeWords.contains(previous) {
            mark(from: nil, to: year - 1)
        } else {
            mark(from: year, to: year)
        }
    }

    /// Widens the years to hold these too, so "2010 to 2015" is the whole stretch.
    private mutating func mark(from: Int?, to: Int?) {
        guard let known = span else {
            span = (from, to)
            return
        }
        span = (from: [known.from, from].compactMap(\.self).min(), to: [known.to, to].compactMap(\.self).max())
    }

    /// "2010s", "90s", "80's", and "nineties" as the first year of the decade.
    private func decade(_ word: String, latest: Int) -> Int? {
        if let place = PhraseConstants.decadeNames.firstIndex(of: word) {
            return PhraseConstants.firstNamedDecade + place * PhraseConstants.yearsInDecade
        }
        guard word.hasSuffix("0s"), let number = Int(word.dropLast()) else { return nil }
        if number >= PhraseConstants.earliestYear { return number <= latest ? number : nil }
        guard word.count == PhraseConstants.shortDecadeLength else { return nil }
        let recent = PhraseConstants.thisCentury + number
        return recent <= latest ? recent : recent - PhraseConstants.yearsInCentury
    }
}

nonisolated extension String {
    /// Whether one letter added, dropped, changed, or swapped with its neighbor turns this into the other word.
    func isOneSlip(from other: String) -> Bool {
        let mine = Array(self), theirs = Array(other)
        guard mine != theirs, abs(mine.count - theirs.count) <= 1 else { return false }
        let same = zip(mine, theirs).prefix { $0 == $1 }.count
        let mineLeft = mine.dropFirst(same), theirsLeft = theirs.dropFirst(same)
        if mineLeft.dropFirst() == theirsLeft.dropFirst() || mineLeft.dropFirst() == theirsLeft || mineLeft == theirsLeft.dropFirst() {
            return true
        }
        return mineLeft.prefix(PhraseConstants.pair).reversed().elementsEqual(theirsLeft.prefix(PhraseConstants.pair))
            && mineLeft.dropFirst(PhraseConstants.pair).elementsEqual(theirsLeft.dropFirst(PhraseConstants.pair))
    }
}
