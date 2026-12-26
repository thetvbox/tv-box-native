import Foundation
import TVBoxData

/// A show's name reduced to its letters and digits, so "Shōgun", "SHOGUN" and "shogun." compare equal.
nonisolated struct TitleKey: Hashable, Sendable {
    let words: [String]

    init(_ text: String) {
        words = text.folding(options: [.caseInsensitive, .diacriticInsensitive, .widthInsensitive], locale: nil)
            .replacing(/&/, with: " and ")
            .split { !$0.isLetter && !$0.isNumber }
            .map(String.init)
    }

    /// The key without a leading "the", which trackers and people drop as often as they keep.
    var withoutArticle: [String] {
        words.first == ImportConstants.article ? Array(words.dropFirst()) : words
    }

    /// Whether another title's words all appear here, in order and side by side.
    func contains(_ other: TitleKey) -> Bool {
        let needle = other.withoutArticle
        guard !needle.isEmpty, needle.count <= words.count else { return false }
        return (0 ... words.count - needle.count).contains { Array(words[$0 ..< $0 + needle.count]) == needle }
    }

    /// Whether two names mean the same show, allowing a slip or two in reading them.
    func isLike(_ other: TitleKey) -> Bool {
        withoutArticle == other.withoutArticle || similarity(to: other) >= ImportConstants.closeName
    }

    /// How alike two names are, from 0 to 1; forgives typos and OCR slips.
    func similarity(to other: TitleKey) -> Double {
        Likeness.share(of: withoutArticle.joined(separator: " "), and: other.withoutArticle.joined(separator: " "))
    }
}
