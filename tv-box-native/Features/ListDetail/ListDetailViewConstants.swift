import Foundation

/// Sizes, link paths, and SF Symbols of List Detail.
enum ListDetailViewConstants {
    static let collageWidth: CGFloat = 180
    static let collageShadow: CGFloat = 16
    static let listsPath = "/lists/"
    static let zoomPrefix = "list-"
    static let nameLineLimit = 2

    enum Symbol {
        static let missing = "list.bullet.rectangle"
        static let empty = "rectangle.stack.badge.plus"
        static let remove = "minus.circle"
        static let share = "square.and.arrow.up"
        static let more = "ellipsis"
        static let delete = "trash"
    }
}
