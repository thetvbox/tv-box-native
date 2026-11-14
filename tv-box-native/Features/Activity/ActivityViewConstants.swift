import Foundation

/// Sizes, limits, and SF Symbols of Activity.
enum ActivityViewConstants {
    static let rowMonogramSize: CGFloat = 36
    static let rowPosterWidth: CGFloat = 40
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

    enum Symbol {
        static let filter = "line.3.horizontal.decrease.circle"
        static let filterOn = "line.3.horizontal.decrease.circle.fill"
        static let clearFilters = "xmark.circle"
        static let openShow = "tv"
        static let profile = "person.crop.circle"
        static let diary = "book"
        static let empty = "person.2.wave.2"
        static let findPeople = "person.badge.plus"
        static let everyone = "globe"
        static let chevron = "chevron.forward"
        static let compare = "chart.bar.xaxis"
    }
}
