import Foundation

/// Something the member brought to import: a file of any kind, pasted text, or a picture such as a screenshot or a scan.
public nonisolated enum ImportInput: Sendable {
    case file(name: String, data: Data)
    case text(String)
    case image(Data)
}

/// What only the app can read: the text in pictures and PDFs, and in a preview of a file TV Box can't open itself.
public protocol DocumentVision: Sendable {
    /// What the picture says, and how big each run of words is.
    func text(inImage data: Data) async -> PictureText
    /// The PDF's text, read from its pages' pictures when it has no text of its own.
    func text(inPDF data: Data) async -> String
    /// The text in a picture of the file's first pages, for Pages, Numbers, Keynote, RTF, and anything else.
    func text(previewing data: Data, named name: String) async -> String
    /// How far the picture looks from each of TMDB's posters, by its path; near 0 is the same artwork, and one that can't load is left out.
    func distances(from picture: Data, to posters: [String]) async -> [String: Double]
}

/// What an input turned out to hold, ready to be read for episodes.
nonisolated enum ImportDocument: Equatable, Sendable {
    /// A tracker's own export, read exactly.
    case history(ImportedHistory)
    /// Rows of cells, the first row usually naming the columns.
    case table([[String]])
    /// Free text: notes or a list.
    case text(String)
    /// A photo, a screenshot, or a scan, which could be a poster as easily as a list.
    case picture(Picture)
}
