import Foundation

/// Search and List Detail identifiers, kept apart so the shared list stays short.
extension AccessibilityID {
    enum Search {
        static let screen = "search.screen"
        static let trending = "search.trending"
        static let results = "search.results"
        static let browse = "search.browse"
        static let retry = "search.retry"
        static let filters = "search.filters"
        static let clearFilters = "search.clear-filters"
        static let clearRecents = "search.clear-recents"
        static let topChart = "search.top-chart"
        static let chartPicker = "search.chart-picker"
        static let leaving = "search.leaving"
        static let loading = "search.loading"
        static let picks = "search.picks"
        static let ask = "search.ask"
        static let askAnswer = "search.ask-answer"
        static let askUnclear = "search.ask-unclear"

        /// One example plain-words search on the front page, by its place.
        static func askExample(_ index: Int) -> String {
            "search.ask-example.\(index)"
        }

        /// One streaming service's chip over the Top 10, by the service's id, such as `search.service.netflix`.
        static func serviceChip(_ service: String) -> String {
            "search.service.\(service)"
        }
    }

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
