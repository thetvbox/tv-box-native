import Foundation

/// Something the member brought to import: a file of any kind, pasted text, or a picture such as a screenshot or a scan.
public nonisolated enum ImportInput: Sendable {
    case file(name: String, data: Data)
    case text(String)
    case image(Data)
}

/// What only the app can read: the text in pictures and PDFs, and in a preview of a file TV Box can't open itself.
public protocol DocumentVision: Sendable {
    /// The picture's text, a table's cells separated by tabs, one row per line.
    func text(inImage data: Data) async -> String
    /// The PDF's text, read from its pages' pictures when it has no text of its own.
    func text(inPDF data: Data) async -> String
    /// The text in a picture of the file's first pages, for Pages, Numbers, Keynote, RTF, and anything else.
    func text(previewing data: Data, named name: String) async -> String
}

/// What an input turned out to hold, ready to be read for episodes.
nonisolated enum ImportDocument: Equatable, Sendable {
    /// A tracker's own export, read exactly.
    case history(ImportedHistory)
    /// Rows of cells, the first row usually naming the columns.
    case table([[String]])
    /// Free text: notes, a list, or what a screenshot says.
    case text(String)
}
