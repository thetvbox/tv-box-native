import Foundation

/// Sizes, limits, and SF Symbols of Show Detail.
enum ShowDetailViewConstants {
    static let heroHeight: CGFloat = 340
    static let heroPosterWidth: CGFloat = 104
    static let heroPosterOverlap: CGFloat = 96
    static let heroFadeStart = 0.45
    static let heroFadeEnd = 1.0
    static let titleRevealOffset: CGFloat = 260
    static let overviewLineLimit = 4
    static let overviewExpandableLength = 220
    static let episodeOverviewLineLimit = 2
    static let episodeOverviewExpandableLength = 110
    static let logoSize: CGFloat = 44
    static let logoCornerRadius: CGFloat = 10
    static let starSpacing: CGFloat = 6
    static let ratingTapSlop: CGFloat = 6
    static let ratingFractionDigits = 1
    static let genreLimit = 2
    static let actionMinimumScale = 0.8
    static let secondsPerMinute = 60

    enum Symbol {
        static let nextUp = "arrow.down.circle"
        static let starFull = "star.fill"
        static let starHalf = "star.leadinghalf.filled"
        static let starEmpty = "star"
        static let watched = ShowsViewConstants.Symbol.watched
        static let unwatched = "circle"
        static let notAired = "clock"
        static let nowWatching = "play.circle"
        static let nowWatchingOn = "play.circle.fill"
        static let watchlist = "bookmark"
        static let watchlistOn = "bookmark.fill"
        static let lists = "text.badge.plus"
        static let more = "ellipsis"
        static let drop = "xmark.bin"
        static let pickUp = "arrow.uturn.backward.circle"
        static let markAll = "checkmark.circle.badge.plus"
        static let upToHere = "arrow.up.to.line"
        static let calendar = ShowsViewConstants.Symbol.calendar
        static let unknownDate = ShowsViewConstants.Symbol.unknownDate
        static let unmark = "minus.circle"
        static let rewatch = "arrow.counterclockwise"
        static let delete = "trash"
        static let streaming = "play.tv"
        static let share = "square.and.arrow.up"
        static let group = "person.2.fill"
        static let finished = "flag.checkered"
        static let listChecked = "checkmark.circle.fill"
        static let listUnchecked = "circle"
        static let newList = "plus"
        static let emptyLists = "list.bullet.rectangle"
    }
}
