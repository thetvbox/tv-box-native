import Foundation

/// Sizes and SF Symbols of List Detail.
enum ListDetailViewConstants {
    static let collageWidth: CGFloat = 180
    static let collageShadow: CGFloat = 16
    static let zoomPrefix = "list-"
    static let reorderPosterWidth: CGFloat = 36

    enum Symbol {
        static let missing = "list.bullet.rectangle"
        static let empty = "rectangle.stack.badge.plus"
        static let remove = "minus.circle"
        static let share = "square.and.arrow.up"
        static let delete = "trash"
        static let reorder = "arrow.up.arrow.down"
    }
}
