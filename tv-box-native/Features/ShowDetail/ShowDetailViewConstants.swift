import Foundation

/// Sizes, limits, and SF Symbols of Show Detail.
nonisolated enum ShowDetailViewConstants {
    /// The hero is square, as Home's tiles nearly are, until a wide screen would make it fill the page.
    static let heroMaximumHeight: CGFloat = 520
    static let heroShortHeight: CGFloat = 220
    static let heroPosterBlur: CGFloat = 40
    static let heroFadeStart = 0.35
    static let heroFadeMiddle = 0.68
    static let heroFadeMiddleOpacity = 0.72
    static let heroFadeEnd = 0.95
    static let titleRevealOffset: CGFloat = 340
    static let logoWidth: CGFloat = 270
    static let logoHeight: CGFloat = 96
    static let logoShadowOpacity = 0.6
    /// Title art darker than this on a dark page, or lighter than the other on a light one, is drawn in the text's colour.
    static let logoTooDark = 0.22
    static let logoTooLight = 0.7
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
    static let placeholderNumberMinimumScale = 0.8
    static let listCoverWidth: CGFloat = 40
    static let tomato = "🍅"
    static let popcorn = "🍿"
    static let groupMonogramSize: CGFloat = 36
    static let logoSize: CGFloat = 44
    static let logoCornerRadius: CGFloat = 10
    static let starSpacing: CGFloat = 6
    static let ratingFractionDigits = 1
    static let friendFaceSize: CGFloat = 20
    /// How much each friend's face tucks under the one before, as a share of its width.
    static let friendFaceOverlap: CGFloat = 0.3
    static let friendFaceRing: CGFloat = 1.5
    static let friendFaces = 3
    /// Stand in for the sites' numbers while they load; only their shapes show.
    static let placeholderRating = "0.0"
    static let placeholderPercent = "00%"
    static let nextStillWidth: CGFloat = 112
    /// The next episode's still on the card, apart from the same one in the list, for the sheet to zoom out of.
    static let nextStillSource = "show-detail.next-still"
    static let nextCardCornerRadius: CGFloat = 22
    static let secondsPerMinute = 60

    static let seasonRingSize: CGFloat = 40
    static let seasonRingWidth: CGFloat = 3.5
    static let seasonPillInset: CGFloat = 3
    /// Rings fill from the top, as Activity's do.
    static let ringStartDegrees = -90.0
    static let watchLogoSize: CGFloat = 24
    static let watchLogoCornerRadius: CGFloat = 6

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
        static let hide = "eye.slash"
        static let nowWatching = "play.circle"
        static let watchlist = "bookmark"
        static let watchlistOn = "bookmark.fill"
        static let lists = "text.badge.plus"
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
