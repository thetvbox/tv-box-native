import Foundation

/// Show Detail's identifiers.
extension AccessibilityID {
    enum Partway {
        static let open = "partway.open"
        static let season = "partway.season"
        static let episode = "partway.episode"
        static let save = "partway.save"
        static let everything = "partway.everything"
        static let retry = "partway.retry"
    }

    enum ShowDetail {
        static let screen = "show-detail.screen"
        static let share = "show-detail.share"
        static let rating = "show-detail.rating"
        static let start = "show-detail.start"
        static let watchlist = "show-detail.watchlist"
        static let lists = "show-detail.lists"
        static let episodesPane = "show-detail.episodes-pane"
        static let progress = "show-detail.progress"
        static let markAll = "show-detail.mark-all"
        static let nextUp = "show-detail.next-up"
        static let standing = "show-detail.standing"
        static let logRewatch = "show-detail.log-rewatch"
        static let streaming = "show-detail.streaming"
        static let watchOn = "show-detail.watch-on"
        static let markNextUp = "show-detail.mark-next-up"
        static let retryNextUp = "show-detail.retry-next-up"
        static let seasonMenu = "show-detail.season-menu"
        static let seasonRating = "show-detail.season-rating"
        static let newList = "show-detail.new-list"
        static let retry = "show-detail.retry"
        static let retryParts = "show-detail.retry-parts"
        static let retrySeason = "show-detail.retry-season"
        static let retryLists = "show-detail.retry-lists"
        static let retryProviders = "show-detail.retry-providers"
        static let catchUp = "show-detail.catch-up"
        static let catchUpAgain = "show-detail.catch-up-again"

        static let episodeSheet = "show-detail.episode-sheet"
        static let revealSynopsis = "show-detail.episode-sheet.reveal"
        static let episodeMark = "show-detail.episode-mark"
        static let episodeDate = "show-detail.episode-date"
        static let retryEpisodeGroup = "show-detail.retry-episode-group"
        static let rewatch = "show-detail.rewatch"
        static let groupScore = "show-detail.group-score"
        static let ratingAsk = "show-detail.rating-ask"
        static let estimatedRating = "show-detail.estimated-rating"
        static let seasonGroupRating = "show-detail.season-group-rating"
        static let imdb = "show-detail.imdb"
        static let rottenTomatoes = "show-detail.rotten-tomatoes"

        /// The watched checkmark of one episode, such as `show-detail.episode.1x3`.
        static func episode(season: Int, number: Int) -> String {
            "show-detail.episode.\(season)x\(number)"
        }

        /// The rest of one episode's row, which opens its page, such as `show-detail.episode-details.1x3`.
        static func episodeDetails(season: Int, number: Int) -> String {
            "show-detail.episode-details.\(season)x\(number)"
        }

        /// One genre under the overview, such as `show-detail.genre.18`.
        static func genre(_ id: Int) -> String {
            "show-detail.genre.\(id)"
        }

        /// One season's progress card, such as `show-detail.season-progress.2`.
        static func seasonProgress(_ season: Int) -> String {
            "show-detail.season-progress.\(season)"
        }
    }
}
