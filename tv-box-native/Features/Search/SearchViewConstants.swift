import SwiftUI
import TVBoxDesignSystem

/// Motion and SF Symbols of Search.
enum SearchViewConstants {
    static let trendingSection = "trending"
    static let picksSection = "picks"
    static let gridSection = "grid"
    static let titlesSection = "titles"
    static let shelfLimit = 10
    /// Picks are wide cards like the TV app's, one and a peek of the next on a phone.
    static let pickWidth: CGFloat = 272
    static let widestPickShare = 0.88
    private static let widescreenWidth: CGFloat = 16
    private static let widescreenHeight: CGFloat = 9
    static let pickAspectRatio = widescreenWidth / widescreenHeight
    static let pickPlaceholders = 3
    static let pickGenres = 2
    static let influencePosterWidth: CGFloat = 32
    /// Tune Picks keeps the picks in view as small posters, five and a peek of the next on a phone.
    static let previewPosterWidth: CGFloat = 62
    static let previewPlaceholders = 8
    static let previewPosterScale = 0.6
    static let genreSymbolWidth: CGFloat = 32
    /// Genre rows sit closer than a form's own, so the main ones and what's under them fit a phone together.
    static let genreRowInsets = EdgeInsets(
        top: Metrics.spacingBullet, leading: Metrics.spacingSmall, bottom: Metrics.spacingBullet, trailing: Metrics.spacingSmall
    )
    static let voteSize: CGFloat = 36
    static let genreBarHeight: CGFloat = 5
    static let tuneServiceWidth: CGFloat = 68
    static let tuneServiceLogoSize: CGFloat = 52
    static let chosenRingWidth: CGFloat = 3
    static let unchosenOpacity = 0.45
    static let fannedPosters = 4
    static let fannedPosterWidth: CGFloat = 24
    static let fannedOverlap: CGFloat = 10
    static let fannedBorder: CGFloat = 1.5
    /// Placeholder posters while a grid loads: enough to fill a phone's screen.
    static let gridPlaceholders = 12
    static let shelfPosterWidth: CGFloat = 112
    static let serviceTileWidth: CGFloat = 76
    static let serviceLogoSize: CGFloat = 60
    static let serviceLogoCorner: CGFloat = 14
    static let serviceNameLines = 2
    static let rankSize: CGFloat = 56
    static let genreColumns = 2
    static let genreTileHeight: CGFloat = 56
    /// Stand-in service chips while the charts load, and the words they blur out.
    static let placeholderServices = 4
    static let placeholderServiceName = "Service"
    /// The zoom section of the stand-in chart, before any service's chart has loaded.
    static let placeholderSection = "loading"
    static let topList = "top"
    static let arrivingList = "arriving"
    static let leavingList = "leaving"

    /// The zoom section of one of a service's chart lists, such as "chart.netflix.top".
    static func chartSection(_ service: String, _ list: String) -> String {
        "chart.\(service).\(list)"
    }

    /// The zoom source of a show's poster in one section, kept apart from the same show's poster in another.
    static func zoom(_ section: String, _ id: Int) -> String {
        "search.\(section).\(id)"
    }

    enum Symbol {
        static let platform = "play.tv"
        static let intelligence = "apple.intelligence"
        static let example = "sparkle.magnifyingglass"
        static let tune = "slider.horizontal.3"
        static let chart = "chart.bar.fill"
        static let trending = "flame.fill"
        static let new = "sparkles"
        static let more = "hand.thumbsup"
        static let less = "minus.circle"
        static let moreGenre = "hand.thumbsup"
        static let lessGenre = "hand.thumbsdown"
        static let expand = "chevron.down"
        static let chosen = "checkmark.circle.fill"
        static let notInterested = "hand.thumbsdown"
        static let genre = "theatermasks"
        static let recent = "clock.arrow.circlepath"
        static let filter = "line.3.horizontal.decrease"
        static let filterOn = "line.3.horizontal.decrease.circle.fill"
        static let clear = "xmark.circle"
        static let remove = "xmark"
        static let addToWatchlist = "bookmark"
        static let removeFromWatchlist = "bookmark.slash"
        static let share = "square.and.arrow.up"
        static let chevron = "chevron.forward"
    }
}
