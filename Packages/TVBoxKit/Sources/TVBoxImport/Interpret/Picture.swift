import Foundation

/// A run of words recognized in a picture, and how tall they stand as a share of the picture's height.
public nonisolated struct PictureWords: Equatable, Sendable {
    let text: String
    let height: Double

    public init(text: String, height: Double) {
        self.text = text
        self.height = height
    }
}

/// What a picture says: its lines from top to bottom, a table's cells split by tabs, and each run of words with its size.
public nonisolated struct PictureText: Equatable, Sendable {
    let lines: [String]
    let words: [PictureWords]

    public init(lines: [String] = [], words: [PictureWords] = []) {
        self.lines = lines
        self.words = words
    }

    var text: String {
        lines.joined(separator: "\n")
    }

    /// The words with the biggest first, since a title is usually the largest thing written on a poster.
    var largestFirst: String {
        words.sorted { $0.height > $1.height }.map(\.text).joined(separator: "\n")
    }
}

/// A picture the member brought, with what it says.
nonisolated struct Picture: Equatable, Sendable {
    let data: Data
    let text: PictureText
}

/// What Apple Intelligence sees in a picture: the kind of picture it is, and the shows in it.
public nonisolated struct PictureLook: Equatable, Sendable {
    public enum Kind: Equatable, Sendable {
        /// One show's poster, cover, or title card.
        case poster
        /// Several shows, as a grid of posters or a list of names.
        case shows
        /// A record of episodes someone watched.
        case watched
        case other
    }

    let kind: Kind
    /// The shows' names, the most prominent first.
    let titles: [String]

    public init(kind: Kind, titles: [String]) {
        self.kind = kind
        self.titles = titles
    }
}
