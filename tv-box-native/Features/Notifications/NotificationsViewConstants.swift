import Foundation

/// SF Symbols and sizes of the notifications bell and list.
enum NotificationsViewConstants {
    static let bell = "bell"
    static let delete = "trash"
    static let ratingFractionDigits = 1
    static let unreadDotSize: CGFloat = 8
    static let posterWidth: CGFloat = 36
    static let kindBadgeSize: CGFloat = 18
    static let kindSymbolSize: CGFloat = 9
    static let kindRing: CGFloat = 2
    /// How long an alert waits for its poster before going without.
    nonisolated static let posterPatience: TimeInterval = 15

    enum Symbol {
        static let follow = "person.fill"
        static let rated = "star.fill"
        static let finished = "checkmark"
        static let request = "questionmark"
        static let accepted = "person.fill.checkmark"
    }
}
