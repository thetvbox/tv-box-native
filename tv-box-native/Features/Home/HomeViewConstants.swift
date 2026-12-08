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
    /// TMDB's wide artwork is 16:9, the shape of every in-progress tile.
    static let cardWidthUnits: CGFloat = 16
    static let cardHeightUnits: CGFloat = 9
    static let cardAspectRatio = cardWidthUnits / cardHeightUnits
    static let tileCornerRadius: CGFloat = 14
    static let tileLogoSize: CGFloat = 22
    static let tileProgressHeight: CGFloat = 3
    /// Two tiles across on a phone, more on an iPad.
    static let tileMinimumWidth: CGFloat = 150
    /// One tile across at the largest text sizes.
    static let largeTileMinimumWidth: CGFloat = 300
    static let placeholderTileCount = 4
    static let previewWidth: CGFloat = 320
    static let previewOverviewLines = 4
    static let nameLineLimit = 2
    /// Home shows this many saved shows, two rows of posters on a phone; the title opens the rest.
    static let watchlistPreviewCount = 6
    /// Home shows this many lists, two rows of collages; the title opens the rest.
    static let listsPreviewCount = 4
    static let emptyActionWidth: CGFloat = 260
    static let weekdayHorizonDays = 6

    enum Symbol {
        static let play = "play.fill"
        static let openShow = "tv"
        static let hide = "eye.slash"
        static let removeFromWatchlist = "bookmark.slash"
        static let empty = "play.tv"
        static let findShow = "magnifyingglass"
        static let failed = "exclamationmark.triangle"
        static let airs = "calendar"
        static let seeAll = "chevron.forward"
    }
}
