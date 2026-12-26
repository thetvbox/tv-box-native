import Foundation
import TVBoxData

/// Sizes and SF Symbols of Profile.
enum ProfileViewConstants {
    static let cardCornerRadius: CGFloat = 24
    /// The hours in Watch Time, the page's one large number, and how long they take to roll to a new one.
    static let heroSize: CGFloat = 52
    static let heroRollSeconds = 0.9
    static let chartHeight: CGFloat = 104
    static let chartCornerRadius: CGFloat = 5
    static let barSpacing: CGFloat = 6
    static let widestBar: CGFloat = 34
    static let shortestBar: CGFloat = 4
    /// The beat between one bar rising and the next.
    static let barStagger = 0.025
    /// How far a bar's name shrinks to stay under it at the largest text sizes.
    static let smallestLabelScale = 0.4
    /// How many posters fan out beside a count.
    static let statPosters = 3
    static let libraryRowHeight: CGFloat = 50
    static let rowPosterWidth: CGFloat = 44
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

    enum Symbol {
        // What the hours watched are compared with.
        static let orbits = "globe.americas.fill"
        static let flights = "airplane"
        static let movies = "popcorn.fill"
        static let matches = "soccerball"
        static let marathons = "figure.run"
        static let moonTrips = "moon.stars.fill"
        static let roadTrips = "car.fill"
        static let nights = "bed.double.fill"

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
        static let star = "star.fill"
        static let ratingsEmpty = "star"
        static let yearInReview = "sparkles"
        static let shuffle = "arrow.trianglehead.2.clockwise.rotate.90"
    }
}
