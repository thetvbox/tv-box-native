import SwiftUI
import UniformTypeIdentifiers

/// Sizes, symbols, timings, and file types of Import.
enum ImportViewConstants {
    /// Any file at all: the import reads by what's inside, not by its name.
    static let fileTypes: [UTType] = [.item]
    /// The most screenshots or photos picked at once.
    static let mostPhotos = 30
    static let rowPosterWidth: CGFloat = 40
    static let foundPosterWidth: CGFloat = 52
    static let tileMinimumHeight: CGFloat = 92
    static let tileColumns = 2

    /// How the Apple Intelligence glow looks and moves while reading.
    enum Glow {
        static let lineWidth: CGFloat = 3
        static let blur: CGFloat = 10
        static let turnSeconds = 4.0
        static let fullTurn = 360.0
        static let colors: [Color] = [.blue, .purple, .pink, .orange, .yellow, .cyan, .blue]
    }

    /// How pictures and files are drawn and read for their text.
    enum Reading {
        static let pagesToRead = 10
        static let pageWidth: CGFloat = 1_240
        static let pageHeight: CGFloat = 1_754
        static let pageSize = CGSize(width: pageWidth, height: pageHeight)
        static let previewScale: CGFloat = 2
        static let unnamedFile = "Import"
        /// A gap wider than this many letter heights splits a line into table cells.
        static let cellGap: CGFloat = 1.5
        /// Boxes whose middles are within this share of a letter's height are on the same line.
        static let sameLine: CGFloat = 0.5
    }

    enum Symbol {
        static let hero = "square.and.arrow.down.on.square"
        static let files = "folder"
        static let photos = "photo.on.rectangle.angled"
        static let scan = "doc.viewfinder"
        static let finished = "checkmark.circle.fill"
        static let notFound = "questionmark.square.dashed"
        static let uncertain = "questionmark.circle.fill"
        static let addAll = "plus.circle"
        static let remove = "minus.circle"
    }
}
