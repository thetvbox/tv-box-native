import Foundation
import TVBoxData

/// Sizes and SF Symbols of Profile.
enum ProfileViewConstants {
    static let chartHeight: CGFloat = 120
    /// Half a bar's width in stars, so each bar fills 72% of its half-star step.
    static let chartBarHalfWidth = 0.18
    static let chartCornerRadius: CGFloat = 4
    static let chartDomainPadding = 0.25
    static let chartAxisStars = Array(stride(from: 1.0, through: DataLimits.maximumRating, by: 1.0))
    /// How many posters fan out beside a count.
    static let statPosters = 3
    static let libraryRowHeight: CGFloat = 50
    static let avatarGlowOpacity = 0.35
    static let avatarGlowRadius: CGFloat = 18
    static let rowPosterWidth: CGFloat = 44
    static let collageWidth: CGFloat = 56
    static let shelfPosterWidth: CGFloat = 112
    static let listCardWidth: CGFloat = 128
    /// How many days of the diary the profile shows before See All.
    static let diaryPreviewDays = 3
    /// How many unrated shows the ratings page asks about before Show All.
    static let unratedPreviewCount = 4
    /// The most diary lines the profile shows, so a busy few days still fit on the page.
    static let diaryPreviewLines = 6
    /// How many saved shows the profile's watchlist shelf holds before See All.
    static let watchlistPreviewCount = 12
    /// How faint the other bars go while one is picked.
    static let unselectedBarOpacity = 0.35
    static let newListStroke: CGFloat = 1.5
    static let newListDashLength: CGFloat = 6
    static let newListDashGap: CGFloat = 4
    static let lowestMinimumRating = 3.0
    static let minimumRatings = Array(stride(from: lowestMinimumRating, to: DataLimits.maximumRating, by: DataLimits.ratingStep))

    /// Sizes, light, and motion of Watch Time's card.
    enum WatchTime {
        static let cornerRadius: CGFloat = 24
        static let heroSize: CGFloat = 76
        static let heroSmallestScale = 0.4
        static let heroGlowOpacity = 0.45
        static let heroGlowRadius: CGFloat = 16
        /// How long the hours take to roll to a new number.
        static let rollSeconds = 0.9
        static let skylineHeight: CGFloat = 96
        /// Room over the tallest bar for its hours.
        static let barLabelRoom: CGFloat = 22
        static let barSpacing: CGFloat = 6
        static let widestBar: CGFloat = 26
        static let barCorner: CGFloat = 8
        static let shortestBar: CGFloat = 4
        static let barGlowRadius: CGFloat = 6
        static let barStagger = 0.035
        static let dimBarOpacity = 0.6
        static let quietTextOpacity = 0.85
        /// How far a year's name shrinks to stay under its own bar at the largest text sizes.
        static let smallestLabelScale = 0.4
        /// The most bars that keep every name at the largest text sizes; with more, one in a few is named.
        static let mostLargeLabels = 4
        static let largeLabelStep = 3
        static let rowArtWidth: CGFloat = 36
        static let rowShade = 0.25
    }

    enum Symbol {
        static let disclosure = "chevron.forward"
        static let filter = "line.3.horizontal.decrease.circle"
        static let filterOn = "line.3.horizontal.decrease.circle.fill"
        static let order = "arrow.up.arrow.down"
        static let remove = "bookmark.slash"
        static let pickUp = "arrow.uturn.backward.circle"
        static let newList = "plus"
        static let diaryEmpty = "book.closed"
        static let diary = "book.closed.fill"
        static let watchlist = "bookmark.fill"
        static let dropped = "xmark.bin.fill"
        static let lists = "list.bullet.rectangle.fill"
        static let historyEmpty = "flag.checkered"
        static let watchlistEmpty = "bookmark"
        static let droppedEmpty = "xmark.bin"
        static let listsEmpty = "list.bullet.rectangle"
        static let shows = "star.circle"
        static let finished = "flag.checkered"
        static let share = "square.and.arrow.up"
        static let star = "star.fill"
        static let ratingsEmpty = "star"
        static let yearInReview = "sparkles"
        static let shuffle = "arrow.trianglehead.2.clockwise.rotate.90"
    }
}
