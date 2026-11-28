import SwiftUI

/// Sizes, opacities, and SF Symbols of Home.
enum HomeViewConstants {
    static let cardZoomPrefix = "home.card."
    static let watchlistZoomPrefix = "home.watchlist."
    static let watchlistGridZoomPrefix = "watchlist.grid."

    /// The zoom source of a show's Now Watching card, kept apart from its watchlist poster's.
    static func cardZoom(_ showID: Int) -> String {
        cardZoomPrefix + String(showID)
    }

    static func watchlistZoom(_ showID: Int) -> String {
        watchlistZoomPrefix + String(showID)
    }

    static func watchlistGridZoom(_ showID: Int) -> String {
        watchlistGridZoomPrefix + String(showID)
    }
    static let cardWidthUnits: CGFloat = 16
    static let cardHeightUnits: CGFloat = 10
    static let cardAspectRatio = cardWidthUnits / cardHeightUnits
    static let cardCornerRadius: CGFloat = 28
    static let scrimTopOpacity = 0.15
    static let scrimMiddleOpacity = 0.45
    static let scrimMiddle = 0.4
    static let scrimBottomOpacity = 0.9
    static let driftScale = 1.12
    static let driftDistance: CGFloat = 24
    static let markButtonSize: CGFloat = 48
    /// How much of the width a Continue Watching card takes when another follows, leaving the rest for it to peek in.
    static let continueWatchingPeek = 0.9
    static let continueWatchingWideColumns = 2
    /// How many shows Continue Watching holds before it offers See All.
    static let continueWatchingSeeAllCount = 4
    static let logoSize: CGFloat = 30
    static let previewWidth: CGFloat = 320
    static let previewOverviewLines = 4
    static let nameLineLimit = 2
    static let shelfPosterWidth: CGFloat = 116
    static let listTileWidth: CGFloat = 150
    static let rowPosterWidth: CGFloat = 48
    static let rowThumbnailWidth: CGFloat = 116
    static let stillAspectRatio = ShowDetailViewConstants.stillAspectRatio
    static let rowMarkSize: CGFloat = 36
    static let statusLineLimit = 2
    static let progressMinimumWidth: CGFloat = 4
    static let progressTrackOpacity = 0.45
    static let placeholderRowCount = 3
    static let emptyActionWidth: CGFloat = 260
    static let weekdayHorizonDays = 6

    enum Symbol {
        static let play = "play.fill"
        static let markWatched = "checkmark"
        static let marking = "checkmark.circle.fill"
        static let openShow = "tv"
        static let hide = "eye.slash"
        static let removeFromWatchlist = "bookmark.slash"
        static let empty = "play.tv"
        static let findShow = "magnifyingglass"
        static let failed = "exclamationmark.triangle"
    }
}
