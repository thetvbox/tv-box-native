import Foundation

/// The telling words of a story, to see how much of it another telling shares.
nonisolated struct Story: Sendable {
    private let words: Set<String>

    init(_ text: String) {
        words = Self.telling(text)
    }

    /// Two words in common, or the only one there is.
    var enough: Int { max(1, min(words.count, StoryConstants.enoughShared)) }

    func shared(with other: String) -> Int {
        let theirs = Self.telling(other)
        return words.count { word in theirs.contains { $0.hasPrefix(word) || word.hasPrefix($0) } }
    }

    /// The words that say something, cut to their start so "chemist" meets "chemistry".
    private static func telling(_ text: String) -> Set<String> {
        let words = SearchVocabulary.key(text).split(separator: " ").map(String.init)
        return Set(words.filter { word in
            word.count >= StoryConstants.shortestWord && !SearchVocabulary.filler.contains(word) && !SearchVocabulary.plain.contains(word)
        }.map { word in
            String((word.hasSuffix("s") ? word.dropLast() : word[...]).prefix(StoryConstants.stem))
        })
    }
}

nonisolated enum StoryConstants {
    static let shortestWord = 4
    static let stem = 5
    static let enoughShared = 2
}
