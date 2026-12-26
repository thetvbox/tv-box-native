import Foundation

/// List Detail's identifiers.
extension AccessibilityID {
    enum ListDetail {
        static let screen = "list-detail.screen"
        static let share = "list-detail.share"
        static let retry = "list-detail.retry"
        static let reorderSheet = "list-detail.reorder-sheet"

        /// One show's poster on a list, by TMDB ID.
        static func show(_ showID: Int) -> String {
            "list-detail.show.\(showID)"
        }
    }
}
