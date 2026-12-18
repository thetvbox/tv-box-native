import Foundation

/// Sizes and SF Symbols of a member's diary of one show.
enum ShowDiaryViewConstants {
    static let posterWidth: CGFloat = 140
    static let posterShadow: CGFloat = 12

    enum Symbol {
        static let openShow = "tv"
        static let empty = "book.closed"
        static let rewatch = "arrow.trianglehead.2.clockwise"
        static let hidden = "eye.slash"
    }
}
