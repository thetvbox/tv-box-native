import SwiftUI

/// Sizes, timings, and SF Symbols of Year in Review.
enum RecapViewConstants {
    static let yearSize: CGFloat = 112
    static let heroSize: CGFloat = 88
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
    static let chartMuted = 0.3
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
