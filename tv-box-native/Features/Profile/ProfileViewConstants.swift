import Foundation
import TVBoxData

/// Sizes and SF Symbols of Profile.
enum ProfileViewConstants {
    static let chartHeight: CGFloat = 120
    /// Watch Time's chart at the largest text sizes, so the year labels under it keep room.
    static let watchTimeChartTallHeight: CGFloat = 180
    /// Half a bar's width in stars, so each bar fills 72% of its half-star step.
    static let chartBarHalfWidth = 0.18
    static let chartCornerRadius: CGFloat = 4
    static let chartDomainPadding = 0.25
    static let chartAxisStars = Array(stride(from: 1.0, through: DataLimits.maximumRating, by: 1.0))
    static let librarySymbolSize: CGFloat = 30
    static let librarySymbolCorner: CGFloat = 8
    static let libraryRowHeight: CGFloat = 50
    static let avatarGlowOpacity = 0.35
    static let avatarGlowRadius: CGFloat = 18
    static let rowPosterWidth: CGFloat = 44
    static let collageWidth: CGFloat = 56
    static let shelfPosterWidth: CGFloat = 112
    static let listCardWidth: CGFloat = 128
    /// How many days of the diary the profile shows before See All.
    static let diaryPreviewDays = 3
    /// The most diary lines the profile shows, so a busy few days still fit on the page.
    static let diaryPreviewLines = 6
    /// How many saved shows the profile's watchlist shelf holds before See All.
    static let watchlistPreviewCount = 12
    /// How faint the other bars go while one is picked.
    static let unselectedBarOpacity = 0.35
    /// Watch Time's bars: slim and rounded, with the hours over each while there are few enough to fit.
    static let watchTimeBarWidth: CGFloat = 30
    static let watchTimeBarCorner: CGFloat = 8
    static let mostLabeledBars = 6
    /// The share of the tallest bar the shortest one still rises.
    static let shortestBarShare = 0.03
    static let newListStroke: CGFloat = 1.5
    static let newListDashLength: CGFloat = 6
    static let newListDashGap: CGFloat = 4
    static let lowestMinimumRating = 3.0
    static let minimumRatings = Array(stride(from: lowestMinimumRating, to: DataLimits.maximumRating, by: DataLimits.ratingStep))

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
    }
}
