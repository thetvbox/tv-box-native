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
    static let stillWidthUnits: CGFloat = 16
    static let stillHeightUnits: CGFloat = 9
    static let stillAspectRatio = stillWidthUnits / stillHeightUnits
    static let stillWidth: CGFloat = 132
    static let stillCornerRadius: CGFloat = 10
    static let sheetStillCornerRadius: CGFloat = 22
    static let watchedStillOpacity = 0.6
    static let spoilerBlurRadius: CGFloat = 14
    static let placeholderBackdropOpacity = 0.35
    static let listCoverWidth: CGFloat = 40
    /// Narrow enough for the group, IMDb, and Rotten Tomatoes side by side on the smallest phone.
    static let scoreCellMinimumWidth: CGFloat = 96
    static let groupMonogramSize: CGFloat = 36
    static let logoSize: CGFloat = 44
    static let logoCornerRadius: CGFloat = 10
    static let starSpacing: CGFloat = 6
    static let ratingFractionDigits = 1
    static let friendFaceSize: CGFloat = 22
    /// How much each friend's face tucks under the one before, as a share of its width.
    static let friendFaceOverlap: CGFloat = 0.3
    static let friendFaceRing: CGFloat = 1.5
    static let friendFaces = 3
    static let friendNames = 2
    /// Stands in for a score while scores load; only its shape shows.
    static let placeholderScore = "0.0★"
    static let placeholderScores = 3
    static let actionMinimumScale = 0.8
    static let actionLines = 2
    static let nextStillWidth: CGFloat = 112
    static let nextMarkSize: CGFloat = 44
    /// The words blurred out while where the show streams is on its way.
    static let placeholderService = "Watch on Service"
    static let nextCardCornerRadius: CGFloat = 22
    /// Lets the zoom into the page finish before it scrolls to the next episode.
    static let focusDelayMilliseconds = 450
    static var focusDelay: Duration { .milliseconds(focusDelayMilliseconds) }
    static let secondsPerMinute = 60

    /// Narrow enough for three season cards across a phone.
    static let seasonCellMinimumWidth: CGFloat = 104
    static let seasonCellCornerRadius: CGFloat = 14
    static let currentSeasonStroke: CGFloat = 1.5
    static let watchLogoSize: CGFloat = 52
    static let watchLogoCornerRadius: CGFloat = 12
    /// The anchor the season cards scroll to, at the top of the episode list.
    static let episodesAnchor = "show-detail.episodes"

    enum Symbol {
        static let play = "play.fill"
        static let markNext = "checkmark"
        static let starFull = "star.fill"
        static let starHalf = "star.leadinghalf.filled"
        static let starEmpty = "star"
        static let watched = ShowsViewConstants.Symbol.watched
        static let unwatched = "circle"
        static let notAired = "clock"
        static let spoiler = "eye.slash"
        static let reveal = "eye"
        static let disclosure = "chevron.right"
        static let externalLink = "arrow.up.forward"
        static let nowWatching = "play.circle"
        static let nowWatchingOn = "checkmark.circle.fill"
        static let watchlist = "bookmark"
        static let watchlistOn = "bookmark.fill"
        static let lists = "text.badge.plus"
        static let seasonActions = "ellipsis.circle"
        static let seasonChooser = "chevron.down"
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
        static let seasonDone = "checkmark.circle.fill"
        static let listChecked = "checkmark.circle.fill"
        static let listUnchecked = "circle"
        static let newList = "plus"
        static let emptyLists = "list.bullet.rectangle"
    }
}
