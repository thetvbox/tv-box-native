import Foundation

/// Sizes and SF Symbols shared by every screen that shows posters.
nonisolated enum ShowsViewConstants {
    static let posterWidthUnits: CGFloat = 2
    static let posterHeightUnits: CGFloat = 3
    static let posterAspectRatio = posterWidthUnits / posterHeightUnits
    static let posterCornerRadius: CGFloat = 12
    static let thumbnailCornerRadius: CGFloat = 6
    static let collageSpacing: CGFloat = 1
    static let collageColumns = 2
    static let listCoverWidth: CGFloat = 48
    static let gridMinimumWidth: CGFloat = 108
    static let shelfPosterWidth: CGFloat = 112
    static let shelfLimit = 10
    static let rankSize: CGFloat = 56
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
    /// Services to choose from, four across a phone, each the size of a small app icon.
    static let serviceTileWidth: CGFloat = 68
    static let serviceNameScale = 0.8
    static let serviceLogoSize: CGFloat = 52
    static let serviceLogoCorner: CGFloat = 14
    static let chosenRingWidth: CGFloat = 3
    /// How far what isn't chosen steps back once something is.
    static let unchosenOpacity = 0.45
    /// How many services show before asking to see them all: two rows on a phone.
    static let mainServices = 8
    /// Small posters over a sheet of choices, five and a peek of the next on a phone.
    static let stripPosterWidth: CGFloat = 62
    static let stripPlaceholders = 8
    static let stripPosterScale = 0.6
    static let stripLimit = 20
    static let fannedPosters = 4
    static let fannedPosterWidth: CGFloat = 24
    static let fannedOverlap: CGFloat = 0.4
    static let fannedBorder: CGFloat = 1.5
    static let undoSymbol = "arrow.uturn.backward"

    /// One show's poster with a page to itself, and its own colours behind it.
    enum Showcase {
        static let posterWidth: CGFloat = 164
        static let posterShare = 0.29
        /// Larger where the poster has little under it.
        static let largePosterWidth: CGFloat = 236
        static let largePosterShare = 0.42
        static let shadowOpacity = 0.35
        static let shadowRadius: CGFloat = 24
        static let backdropHeight: CGFloat = 480
        static let backdropRise: CGFloat = 140
        /// How much wider than the page it is, shared by both sides.
        static let backdropSpill: CGFloat = 280
        static let backdropBlur: CGFloat = 50
        static let backdropOpacity = 0.55
    }

    enum Symbol {
        static let watched = "checkmark.circle.fill"
        static let start = "play.circle"
        static let addToWatchlist = "bookmark"
        static let removeFromWatchlist = "bookmark.slash"
        static let calendar = "calendar"
        static let unknownDate = "questionmark.circle"
        static let star = "star.fill"
        static let chosen = "checkmark.circle.fill"
        static let expand = "chevron.down"
    }
}
