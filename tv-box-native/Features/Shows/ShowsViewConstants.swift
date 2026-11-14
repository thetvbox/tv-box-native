import Foundation

/// Sizes and SF Symbols shared by every screen that shows posters.
enum ShowsViewConstants {
    static let posterWidthUnits: CGFloat = 2
    static let posterHeightUnits: CGFloat = 3
    static let posterAspectRatio = posterWidthUnits / posterHeightUnits
    static let posterCornerRadius: CGFloat = 12
    static let thumbnailCornerRadius: CGFloat = 6
    static let collageSpacing: CGFloat = 1
    static let collageColumns = 2
    static let gridMinimumWidth: CGFloat = 108
    static let yearLength = 4
    static let artworkTrackOpacity = 0.35
    static let placeholderSymbol = "tv"
    static let undoSymbol = "arrow.uturn.backward"

    enum Symbol {
        static let watched = "checkmark.circle.fill"
        static let calendar = "calendar"
        static let unknownDate = "questionmark.circle"
        static let star = "star.fill"
    }
}
