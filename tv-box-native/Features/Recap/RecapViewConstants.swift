import SwiftUI

/// Sizes, timings, colours, and SF Symbols of Year in Review.
enum RecapViewConstants {
    /// The near-black every page sits on, a touch warmer than pure black so posters glow rather than float.
    static let inkWhite = 0.04
    static let ink = Color(white: inkWhite)
    /// One poster blurred into a page's glow: how soft, how strong, and how rich its colour.
    static let glowBlur: CGFloat = 60
    static let glowOpacity = 0.45
    /// A veil of the page's black over the glow, so white words keep their contrast over the brightest poster.
    static let veilOpacity = 0.45
    static let glowSaturation = 1.3
    /// How much the fade to black at the foot of each page covers, so the words stay crisp.
    static let fadeOpacity = 0.85
    /// The opening page's wall of the year's posters: how many, how many across, its tilt, size, strength, and where it fades.
    static let wallPosters = 12
    static let wallColumns = 4
    static let wallTilt = -8.0
    static let wallScale: CGFloat = 1.15
    static let wallOpacity = 0.85
    static let wallFade = 0.75
    /// The words on a page: white, and a softer white for the lines under the headline figures.
    static let secondaryInkWhite = 0.82
    /// Opaque, so the accessibility audit reads its contrast as people see it rather than blending it over white.
    static let secondaryInk = Color(white: secondaryInkWhite)
    /// Every month's bar but the busiest one.
    static let mutedBarOpacity = 0.2
    static let mutedBar = Color.white.opacity(mutedBarOpacity)
    /// Letter spacing: open for the small caps eyebrows, drawn in for the big figures.
    static let eyebrowTracking: CGFloat = 1.2
    static let figureTracking: CGFloat = -2
    static let yearSize: CGFloat = 112
    static let heroSize: CGFloat = 88
    static let monthSize: CGFloat = 56
    static let minimumTextScale = 0.4
    static let readableWidth: CGFloat = 560
    static let revealThreshold = 0.5
    static let countSeconds = 1.2
    static let revealSeconds = 0.6
    static let revealBounce = 0.3
    static let reveal = Animation.spring(duration: revealSeconds, bounce: revealBounce)
    static let staggerSeconds = 0.06
    static let hiddenScale = 0.85
    static let slideDistance: CGFloat = 40
    static let hintRepeatSeconds = 1.5
    static let chartHeight: CGFloat = 180
    static let chartCornerRadius: CGFloat = 6
    static let monthsPerQuarter = 3
    static let posterColumns = 3
    static let finishedPosterMostRows = 3
    /// Rows of finished shows' posters, most first, fewer on a short screen.
    static let finishedPosterRows = Array((1...finishedPosterMostRows).reversed())
    static let favoriteMost = 5
    static let favoriteFewest = 3
    /// Most-watched shows, most first, fewer on a short screen.
    static let favoriteCounts = Array((favoriteFewest...favoriteMost).reversed())
    static let rewatchLimit = 3
    static let rowPosterWidth: CGFloat = 52
    static let topRatedPosterWidth: CGFloat = 120
    static let entryCornerRadius: CGFloat = 24
    /// How strongly the accent tints the Year in Review card's corner; enough to notice, quiet beside the stats.
    static let entryWashOpacity = 0.18
    static let transitionID = "recap"
    static let shareCardWidth: CGFloat = 360
    static let shareCardHeight: CGFloat = 640
    static let shareCardYearSize: CGFloat = 96
    static let shareCardMarkSize: CGFloat = 28
    static let sharePreviewWidth: CGFloat = 200
    static let sharePreviewTilt = 14.0
    static let shareShadowRadius: CGFloat = 24
    static let shareShadowOpacity = 0.25

    /// The order a page's pieces play in, a stagger apart.
    enum Beat {
        static let hero = 1
        static let caption = 2
        static let detail = 3
        static let extra = 4
    }

    enum Symbol {
        static let open = "sparkles"
        static let forward = "chevron.forward"
        static let swipe = "chevron.up"
        static let share = "square.and.arrow.up"
        static let startOver = "arrow.up.to.line"
    }
}
