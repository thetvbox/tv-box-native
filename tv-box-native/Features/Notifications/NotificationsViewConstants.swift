import Foundation

/// SF Symbols and sizes of the notifications bell and list.
enum NotificationsViewConstants {
    static let bell = "bell"
    static let ratingFractionDigits = 1
    static let avatarSize: CGFloat = 40
    static let unreadDotSize: CGFloat = 8
    static let posterWidth: CGFloat = 36

    /// The keys of a push's payload, as the send-apns function writes them.
    nonisolated enum Payload {
        static let showID = "show_id"
        static let posterPath = "poster_path"
        static let actor = "actor"
    }
}
