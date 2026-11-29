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
    static let scrimTopOpacity = 0.15
    static let scrimMiddleOpacity = 0.45
    static let scrimMiddle = 0.4
    static let scrimBottomOpacity = 0.9
    static let driftScale = 1.12
    static let driftDistance: CGFloat = 24
    /// The shortest a show's tile in Home's grid stands; it grows with the text rather than cutting it off.
    static let tileMinimumHeight: CGFloat = 190
    static let tileCornerRadius: CGFloat = 24
    static let tileMarkSize: CGFloat = 40
    static let tileLogoSize: CGFloat = 24
    static let tileProgressHeight: CGFloat = 4
    /// Two tiles across on a phone, more on an iPad.
    static let tileMinimumWidth: CGFloat = 150
    /// One tile across at the largest text sizes.
    static let largeTileMinimumWidth: CGFloat = 300
    static let caughtUpMinimumWidth: CGFloat = 96
    static let placeholderTileCount = 4
    static let previewWidth: CGFloat = 320
    static let previewOverviewLines = 4
    static let nameLineLimit = 2
    static let shelfPosterWidth: CGFloat = 116
    static let listTileWidth: CGFloat = 150
    static let progressMinimumWidth: CGFloat = 4
    static let progressTrackOpacity = 0.45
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
        static let ready = "play.circle.fill"
        static let airs = "calendar"
    }
}
