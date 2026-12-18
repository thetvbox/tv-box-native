import SwiftUI
import UniformTypeIdentifiers

/// Sizes, symbols, and file types of Import Watch History.
enum ImportViewConstants {
    /// TV Time's export is a CSV, Trakt's a JSON list; some apps save a CSV as plain text.
    static let fileTypes: [UTType] = [.commaSeparatedText, .json, .plainText]
    static let heroSymbolSize: CGFloat = 52
    static let rowPosterWidth: CGFloat = 40

    enum Symbol {
        static let hero = "square.and.arrow.down.on.square"
        static let tvTime = "tv"
        static let trakt = "list.bullet.rectangle"
        static let chooseFile = "folder"
        static let finished = "checkmark.circle.fill"
        static let notFound = "questionmark.square.dashed"
    }
}
