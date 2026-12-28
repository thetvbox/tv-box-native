import Foundation

/// The Activity tab's identifiers, kept apart so the shared list stays short.
extension AccessibilityID {
    enum Activity {
        static let screen = "activity.screen"
        static let watching = "activity.watching"
        static let seeAllWatching = "activity.see-all-watching"
        static let kind = "activity.kind"
        static let showMore = "activity.show-more"
        static let findPeople = "activity.find-people"
        /// The same from an empty feed.
        static let findFirstPeople = "activity.find-first-people"
        static let retry = "activity.retry"
        static let newCount = "activity.new-count"

        /// One friend's show on the Watching Now shelf or grid, such as `activity.tile.<id>`.
        static func tile(_ id: String) -> String {
            "activity.tile.\(id)"
        }

        /// A friend's face and name over what they did or are watching.
        static func friend(_ username: String) -> String {
            "activity.friend.\(username)"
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
