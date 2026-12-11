import Foundation

/// The Activity tab's identifiers, kept apart so the shared list stays short.
extension AccessibilityID {
    enum Activity {
        static let screen = "activity.screen"
        static let scope = "activity.scope"
        static let clearFilters = "activity.clear-filters"
        static let watching = "activity.watching"
        static let seeAllWatching = "activity.see-all-watching"
        static let findPeople = "activity.find-people"
        static let retry = "activity.retry"
        static let newCount = "activity.new-count"
        static let people = "activity.people"
        static let everyonePerson = "activity.person.everyone"
        static let genres = "activity.genres"

        /// One friend's show on the Watching Now shelf or grid, such as `activity.tile.<id>`.
        static func tile(_ id: String) -> String {
            "activity.tile.\(id)"
        }

        /// One row of the feed, such as `activity.row.<id>`.
        static func row(_ id: String) -> String {
            "activity.row.\(id)"
        }

        /// The bookmark on a show's row that saves it to the watchlist.
        static func save(_ showID: Int) -> String {
            "activity.save.\(showID)"
        }

        /// One person's face in the row of people the feed can narrow to.
        static func person(_ id: UUID) -> String {
            "activity.person.\(id.uuidString)"
        }

        /// The Follow button on a follow's row.
        static func followSuggested(_ id: String) -> String {
            "activity.follow.\(id)"
        }
    }
}
