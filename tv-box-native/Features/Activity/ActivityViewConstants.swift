import Foundation

/// Sizes, limits, and SF Symbols of Activity.
enum ActivityViewConstants {
    static let rowMonogramSize: CGFloat = 36
    static let cardPosterWidth: CGFloat = 64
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
    static let shelfLimit = 12
    /// Everything and one kind of it are the same feed, so there's only a choice past those two.
    static let fewestKinds = 2
    static let placeholderCards = 4
    /// The narrowest a friend's card gets, so an iPad fits two and a phone one.
    static let cardMinimumWidth: CGFloat = 340
    static let zoomPrefix = "activity-"

    /// The point size an emoji is drawn at for the reactions in a row's menu.
    static let reactionImageSize: CGFloat = 28
    static let reactionChipPadding: CGFloat = 8
    static let reactionMineOpacity = 0.18

    enum Symbol {
        static let removeReaction = "xmark.circle"
        static let new = "sparkles"
        static let openShow = "tv"
        static let profile = "person.crop.circle"
        static let diary = "book"
        static let empty = "person.2.wave.2"
        static let compare = "chart.bar.xaxis"
        static let save = "bookmark"
        static let saved = "bookmark.fill"
    }
}
