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
    /// Two lines for a title on a shelf, a little smaller for the longest, so names show whole and never grow their shelf.
    static let shelfTitleLines = 2
    static let shelfTitleMinimumScale = 0.8
    /// Stand-in words a placeholder card blurs out, about as long as a show's name and year.
    static let placeholderTitle = "Show Title"
    static let placeholderYear = "2026"
    static let placeholderSymbol = "tv"
    static let badgeSize: CGFloat = 24
    static let rowBadgeSize: CGFloat = 18
    static let badgeCornerRatio: CGFloat = 0.25
    static let badgeEdgeOpacity = 0.35
    static let badgeShadowOpacity = 0.25
    static let badgeShadowRadius: CGFloat = 2
    static let badgeInset: CGFloat = 6
    static let rowBadgeInset: CGFloat = 3
    static let undoSymbol = "arrow.uturn.backward"

    enum Symbol {
        static let watched = "checkmark.circle.fill"
        static let calendar = "calendar"
        static let unknownDate = "questionmark.circle"
        static let star = "star.fill"
    }
}
