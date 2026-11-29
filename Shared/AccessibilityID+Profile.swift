import Foundation

/// The profile screen's identifiers, kept apart so the shared list stays short.
extension AccessibilityID {
    enum Profile {
        static let screen = "profile.screen"
        static let settings = "profile.settings"
        static let members = "profile.members"
        static let followers = "profile.followers"
        static let following = "profile.following"
        static let stats = "profile.stats"
        static let ratings = "profile.ratings"
        static let newList = "profile.new-list"
        static let historyOrder = "profile.history-order"
        static let historyFilter = "profile.history-filter"
        static let retry = "profile.retry"
        static let retryFollowList = "profile.retry-follow-list"
        static let share = "profile.share"
        static let filterClear = "profile.filter-clear"
        static let filterDone = "profile.filter-done"
        static let clearFilters = "profile.clear-filters"
        static let retryDetails = "profile.retry-details"
        static let ratingsPage = "profile.ratings-page"
        static let newListCard = "profile.new-list-card"
        static let watchTotals = "profile.watch-totals"
        static let followList = "profile.follow-list"
        static let ratingShows = "profile.rating-shows"

        /// A bar of the rating chart, which picks that rating, such as "profile.rating-bar.4.5".
        static func ratingBar(_ rating: Double) -> String { "profile.rating-bar.\(rating)" }
        /// A link on the profile to one of its pages, by the page's name in lowercase, such as "finished" or "ratings".
        static func library(_ section: String) -> String { "profile.library.\(section)" }
        /// The page a library row opens.
        static func libraryPage(_ section: String) -> String { "profile.library-page.\(section)" }
    }
}
