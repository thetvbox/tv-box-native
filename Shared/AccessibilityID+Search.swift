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
        static let tunePicks = "search.tune-picks"
        static let resetPicks = "search.reset-picks"
        static let picksAge = "search.picks-age"
        static let picksBasedOn = "search.picks-based-on"
        static let allGenres = "search.all-genres"
        static let titles = "search.titles"
        static let thinking = "search.thinking"
        static let people = "search.people"
        static let personHeader = "search.person-header"
        static let guesses = "search.guesses"
        static let corrected = "search.corrected"
        /// The camera inside the search field, and what's on its page.
        static let camera = "search.camera"
        static let shutter = "search.camera.shutter"
        static let cameraPhotos = "search.camera.photos"
        static let cameraLight = "search.camera.light"
        static let openFound = "search.camera.open"
        static let keepLooking = "search.camera.keep-looking"

        /// Someone on the shelf of faces, by their TMDB id.
        static func person(_ id: Int) -> String { "search.person.\(id)" }
        /// Another show the picture could be, by its TMDB id.
        static func otherFound(_ id: Int) -> String { "search.camera.other.\(id)" }

        /// One example search suggested in the empty field, by its place.
        static func example(_ index: Int) -> String {
            "search.example.\(index)"
        }

        /// The button that asks for more, or less, of a genre, by the genre's id.
        static func moreOf(_ genre: Int) -> String { "search.more.\(genre)" }
        static func lessOf(_ genre: Int) -> String { "search.less.\(genre)" }

        /// One streaming service's chip over the Top 10, by the service's id, such as `search.service.netflix`.
        static func serviceChip(_ service: String) -> String {
            "search.service.\(service)"
        }
    }

    /// Choosing by sight, the same in every filter and picker.
    enum Choice {
        /// The posters over the choices, showing what they leave.
        static let preview = "choice.preview"
        /// Shows every service, past the ones most people have.
        static let allServices = "choice.all-services"
        static func service(_ name: String) -> String { "choice.service.\(name)" }
        static func chip(_ title: String) -> String { "choice.chip.\(title)" }
        static func person(_ name: String) -> String { "choice.person.\(name)" }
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
