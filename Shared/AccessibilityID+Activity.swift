import Foundation

/// The Activity tab's identifiers, kept apart so the shared list stays short.
extension AccessibilityID {
    enum Activity {
        static let screen = "activity.screen"
        static let trending = "activity.trending"
        static let popular = "activity.popular"
        static let scope = "activity.scope"
        static let filters = "activity.filters"
        static let clearFilters = "activity.clear-filters"
        static let appliedFilters = "activity.applied-filters"
        static let clearChips = "activity.clear-chips"
        static let watching = "activity.watching"
        static let seeAllWatching = "activity.see-all-watching"
        static let findPeople = "activity.find-people"
        static let retry = "activity.retry"
        static let newCount = "activity.new-count"

        /// One friend's show on the Watching Now shelf or grid, such as `activity.tile.<id>`.
        static func tile(_ id: String) -> String {
            "activity.tile.\(id)"
        }

        /// The reactions under one row of the feed.
        static func reactions(_ id: String) -> String {
            "activity.reactions.\(id)"
        }

        /// One row of the feed, such as `activity.row.<id>`.
        static func row(_ id: String) -> String {
            "activity.row.\(id)"
        }

        /// The bookmark on a show's row that saves it to the watchlist.
        static func save(_ showID: Int) -> String {
            "activity.save.\(showID)"
        }

        /// The Follow button on a follow's row.
        static func followSuggested(_ id: String) -> String {
            "activity.follow.\(id)"
        }
    }
}
