import SwiftUI

/// Sizes, opacities, and SF Symbols of Home.
enum HomeViewConstants {
    static let cardZoomPrefix = "home.card."
    static let airingZoomPrefix = "home.airing."
    static let watchlistZoomPrefix = "home.watchlist."
    static let watchlistGridZoomPrefix = "watchlist.grid."
    static let firstShowZoomPrefix = "home.first."

    /// The zoom source of a show's Continue Watching card, kept apart from its watchlist poster's.
    static func cardZoom(_ showID: Int) -> String {
        cardZoomPrefix + String(showID)
    }

    /// The zoom source of a show in Airing Soon that's in Continue Watching too.
    static func airingZoom(_ showID: Int) -> String {
        airingZoomPrefix + String(showID)
    }

    static func watchlistZoom(_ showID: Int) -> String {
        watchlistZoomPrefix + String(showID)
    }

    static func watchlistGridZoom(_ showID: Int) -> String {
        watchlistGridZoomPrefix + String(showID)
    }

    static func firstShowZoom(_ showID: Int) -> String {
        firstShowZoomPrefix + String(showID)
    }

    /// The popular shows an empty Home offers: whole rows whether they stand three, four, or six across.
    static let firstShowCount = 12

    /// TMDB's wide artwork is 16:9, the shape of a show's preview card.
    static let cardWidthUnits: CGFloat = 16
    static let cardHeightUnits: CGFloat = 9
    static let cardAspectRatio = cardWidthUnits / cardHeightUnits
    /// The shortest a show's tile in Home's grid stands; it grows with the text rather than cutting it off.
    static let tileMinimumHeight: CGFloat = 190
    static let tileCornerRadius: CGFloat = 24
    /// A hairline around each tile, so dark artwork keeps its edge on a dark page.
    static let tileEdgeOpacity = 0.12
    static let tileEdgeWidth: CGFloat = 0.5
    /// Room above a tile's details for the service's logo in its corner.
    static let tileTopInset: CGFloat = 44
    static let scrimTopOpacity = 0.15
    static let scrimMiddleOpacity = 0.45
    static let scrimMiddle = 0.4
    static let scrimBottomOpacity = 0.9
    static let tileLogoSize: CGFloat = 24
    static let logoShadowOpacity = 0.3
    static let logoShadowRadius: CGFloat = 3
    static let captionSpacing: CGFloat = 6
    static let finishedTagSpacing: CGFloat = 2
    static let finishedTagPadding: CGFloat = 5
    static let finishedTagInset: CGFloat = 2
    static let finishedTagOpacity = 0.24
    /// How long a season's watched ticks take to fill, one after another.
    static let tickCascadeSeconds = 0.35
    /// Episodes in a season drawn as separate ticks; a longer season's ticks close up into one bar.
    static let maxEpisodeTicks = 13
    /// The most pieces a closed-up bar is drawn in, so a daily show's long season stays light to draw.
    static let maxBarSegments = 100
    static let tickSpacing: CGFloat = 2
    static let tileProgressHeight: CGFloat = 4
    static let progressTrackOpacity = 0.55
    /// Two tiles across on a phone, more on an iPad.
    static let tileMinimumWidth: CGFloat = 150
    /// One tile across at the largest text sizes.
    static let largeTileMinimumWidth: CGFloat = 300
    /// Caught-up shows as small posters, three or four across on a phone.
    static let caughtUpMinimumWidth: CGFloat = 96
    static let shelfPosterWidth: CGFloat = 116
    static let listTileWidth: CGFloat = 150
    static let placeholderTileCount = 4
    static let previewWidth: CGFloat = 320
    static let emptyActionWidth: CGFloat = 260
    static let weekdayHorizonDays = 6
    static let yearlessDays = 180
    static let airingPosterWidth: CGFloat = 64
    static let airingLogoSize: CGFloat = 18
    /// How far below an icon's middle its words' baseline runs, as a share of its size, so the two look level.
    static let airingIconDrop = 0.26
    /// Airing Soon's days one across on a phone, side by side on a wide screen.
    static let airingDayMinimumWidth: CGFloat = 440

    enum Symbol {
        static let play = "play.fill"
        static let done = "checkmark"
        static let addToCalendar = "calendar.badge.plus"
        static let openShow = "tv"
        static let hide = "eye.slash"
        static let removeFromWatchlist = "bookmark.slash"
        static let empty = "play.tv"
        static let findShow = "magnifyingglass"
        static let importHistory = "square.and.arrow.down"
        static let failed = "exclamationmark.triangle"
        static let toWatchFirst = "rectangle.stack"
        static let news = "sparkles"
    }
}
