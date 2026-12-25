import SwiftUI
import TVBoxDesignSystem

/// Motion and SF Symbols of Search.
enum SearchViewConstants {
    static let trendingSection = "trending"
    static let picksSection = "picks"
    static let gridSection = "grid"
    static let titlesSection = "titles"
    static let guessesSection = "guesses"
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
    static let genreSymbolWidth: CGFloat = 32
    /// Genre rows sit closer than a form's own, so the main ones and what's under them fit a phone together.
    static let genreRowInsets = EdgeInsets(
        top: Metrics.spacingBullet, leading: Metrics.spacingSmall, bottom: Metrics.spacingBullet, trailing: Metrics.spacingSmall
    )
    static let voteSize: CGFloat = 36
    static let genreBarHeight: CGFloat = 5
    /// Placeholder posters while a grid loads: enough to fill a phone's screen.
    static let gridPlaceholders = 12
    static let shelfPosterWidth: CGFloat = 112
    static let serviceTileWidth: CGFloat = 76
    static let serviceLogoSize: CGFloat = 60
    static let serviceLogoCorner: CGFloat = 14
    static let serviceNameLines = 2
    static let rankSize: CGFloat = 56
    static let genreColumns = 2
    static let wideGenreColumns = 4
    static let genreTileHeight: CGFloat = 96
    static let genreShade = 0.85
    static let chartLogoSize: CGFloat = 20
    static let chartLogoCorner: CGFloat = 5
    static let suggestionLogoSize: CGFloat = 28
    static let suggestionLogoCorner: CGFloat = 7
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

    /// People's faces: on their shelf, and larger over their shows, where two people's overlap a little.
    static let portraitSize: CGFloat = 84
    static let headerPortraitSize: CGFloat = 72
    static let portraitSymbolShare: CGFloat = 0.45
    static let portraitOverlap: CGFloat = 0.25
    /// The camera button inside the search field.
    static let fieldButtonSize = CGSize(width: Metrics.minimumTapTarget, height: Metrics.minimumTapTarget)

    /// The camera's page: a frame the shape of a poster, the shutter, and how the shows it finds are laid out.
    nonisolated enum Camera {
        static let frameShare = 0.62
        static let widestFrame: CGFloat = 320
        static let cornerLength = 0.16
        static let cornerRadius: CGFloat = 28
        static let cornerWidth: CGFloat = 4
        static let restingScale = 0.97
        static let breathSeconds = 1.6
        static let shutterSize: CGFloat = 72
        static let shutterInset: CGFloat = 6
        static let shutterRing: CGFloat = 4
        static let sideButtonSize: CGFloat = 52
        static let foundPosterWidth: CGFloat = 96
        static let otherPosterWidth: CGFloat = 72
        static let cardCornerRadius: CGFloat = 32
        static let dimmed = 0.6
        static let shading: [Gradient.Stop] = [
            .init(color: .black.opacity(topShade), location: 0), .init(color: .clear, location: topShadeEnd),
            .init(color: .clear, location: bottomShadeStart), .init(color: .black.opacity(bottomShade), location: 1)
        ]
        private static let topShade = 0.5
        private static let topShadeEnd = 0.2
        private static let bottomShadeStart = 0.5
        private static let bottomShade = 0.7
        static let hintShade = 0.6
        static let settle: Animation = .spring(duration: settleSeconds, bounce: settleBounce)
        private static let settleSeconds = 0.5
        private static let settleBounce = 0.2
        static let pictureQuality = 0.8
        static let queueLabel = "com.thetvbox.ios.camera"
    }

    enum Symbol {
        static let camera = "camera.viewfinder"
        static let person = "person.fill"
        static let photos = "photo.on.rectangle"
        static let lightOn = "flashlight.on.fill"
        static let lightOff = "flashlight.off.fill"
        static let noCamera = "camera.fill"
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
        static let notInterested = "hand.thumbsdown"
        static let recent = "clock.arrow.circlepath"
        static let filter = "line.3.horizontal.decrease"
        static let filterOn = "line.3.horizontal.decrease.circle.fill"
        static let clear = "xmark.circle"
        static let remove = "xmark"
        static let addToWatchlist = "bookmark"
        static let removeFromWatchlist = "bookmark.slash"
        static let share = "square.and.arrow.up"
    }
}
