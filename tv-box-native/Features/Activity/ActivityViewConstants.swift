import Foundation

/// Sizes, limits, and SF Symbols of Activity.
enum ActivityViewConstants {
    /// Wide enough for Following and Everyone side by side in the navigation bar.
    static let scopeWidth: CGFloat = 260
    static let rowMonogramSize: CGFloat = 36
    static let rowPosterWidth: CGFloat = 44
    static let cardPosterWidth: CGFloat = 64
    static let bylineMonogramSize: CGFloat = 22
    static let followedMonogramSize: CGFloat = 22
    static let followedOffset: CGFloat = 8
    static let showNameLines = 2
    static let starSpacing: CGFloat = 2
    static let tileProgressHeight: CGFloat = 4
    static let progressTrackOpacity = 0.35
    static let newDotSize: CGFloat = 9
    static let tileWidth: CGFloat = 112
    /// Wide enough at the largest text sizes for a show's name to wrap between words.
    static let largeTileWidth: CGFloat = 240
    static let tileMonogramSize: CGFloat = 30
    static let tileBadgeOffset: CGFloat = 6
    static let badgeRing: CGFloat = 2
    static let shelfLimit = 8
    static let placeholderRows = 6
    static let zoomPrefix = "activity-"

    /// The point size an emoji is drawn at for the reactions in a row's menu.
    static let reactionImageSize: CGFloat = 28
    static let reactionChipPadding: CGFloat = 8
    static let reactionMineOpacity = 0.18

    enum Symbol {
        static let removeReaction = "xmark.circle"
        static let new = "sparkles"
        static let filter = "line.3.horizontal.decrease.circle"
        static let filterOn = "line.3.horizontal.decrease.circle.fill"
        static let openShow = "tv"
        static let profile = "person.crop.circle"
        static let diary = "book"
        static let empty = "person.2.wave.2"
        static let findPeople = "person.badge.plus"
        static let everyone = "person.2.fill"
        static let clearFilters = "xmark.circle"
        static let removeFilter = "xmark"
        static let chevron = "chevron.forward"
        static let compare = "chart.bar.xaxis"
        static let save = "bookmark"
        static let saved = "bookmark.fill"
    }
}
