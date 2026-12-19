import Foundation

/// Accessibility identifiers shared by the app views and the UI tests.
enum AccessibilityID {
    enum SignIn {
        static let passkey = "sign-in.passkey"
        static let email = "sign-in.email"
        static let apple = "sign-in.apple"
        static let emailClose = "sign-in.email-close"
    }

    enum Form {
        static let emailField = "form.email-field"
        static let emailSubmit = "form.email-submit"
        static let codeField = "form.code-field"
        static let changeEmail = "form.change-email"
        static let resendCode = "form.resend-code"
        static let error = "form.error"
    }

    enum AccountSetup {
        static let link = "account-setup.link"
        static let cancel = "account-setup.cancel"
        static let firstName = "account-setup.first-name"
        static let lastName = "account-setup.last-name"
        static let displayName = "account-setup.display-name"
        static let birthdayPicker = "account-setup.birthday-picker"
        static let signedInAs = "account-setup.signed-in-as"
        static let usernameField = "account-setup.username-field"
        static let usernameAvailable = "account-setup.username-available"
        static let usernameTaken = "account-setup.username-taken"
        static let createSubmit = "account-setup.create-submit"
    }

    enum Onboarding {
        static let title = "onboarding.title"
        static let firstName = "onboarding.first-name"
        static let lastName = "onboarding.last-name"
        static let birthdayPicker = "onboarding.birthday-picker"
        static let displayName = "onboarding.display-name"
        static let advance = "onboarding.advance"
        static let skip = "onboarding.skip"
        static let back = "onboarding.back"
    }

    enum Home {
        static let screen = "home.screen"
        static let summary = "home.summary"
        static let continueWatching = "home.continue-watching"
        static let airingSoon = "home.airing-soon"
        static let watchlist = "home.watchlist"
        static let watchlistSeeAll = "home.watchlist.see-all"
        static let caughtUp = "home.caught-up"
        static let lists = "home.lists"
        static let listsSeeAll = "home.lists.see-all"

        /// One list's tile on Home's shelf, by the list's ID.
        static func list(_ id: UUID) -> String {
            "home.list.\(id.uuidString)"
        }

        /// One show's poster on Home's watchlist shelf, by TMDB ID.
        static func watchlistShow(_ showID: Int) -> String {
            "home.watchlist.\(showID)"
        }
        static let findShow = "home.find-show"
        static let retry = "home.retry"

        /// One show's tile on Home, such as `home.card.136315`.
        static func card(_ showID: Int) -> String {
            "home.card.\(showID)"
        }

    }

    enum AgeCheck {
        static let signOut = "age-check.sign-out"
        static let retry = "age-check.retry"
    }

    enum MemberProfile {
        static let screen = "member-profile.screen"
        static let follow = "member-profile.follow"
        static let compare = "member-profile.compare"
        static let share = "member-profile.share"
        static let retry = "member-profile.retry"
        static let confirmBlock = "member-profile.confirm-block"
        static let unblock = "member-profile.unblock"
        static let reportSheet = "member-profile.report.sheet"
        static let reportDetails = "member-profile.report.details"
        static let reportSend = "member-profile.report.send"
        static let reportBlock = "member-profile.report.block"
    }

    enum ShowDiary {
        static let screen = "show-diary.screen"
        static let openShow = "show-diary.open-show"
        static let retry = "show-diary.retry"
        /// An episode whose name Hide Spoilers holds back, such as `show-diary.hidden.1.4`.
        static func hiddenEpisode(season: Int, number: Int) -> String {
            "show-diary.hidden.\(season).\(number)"
        }
    }

    enum Compare {
        static let screen = "compare.screen"
        static let match = "compare.match"
        static let retry = "compare.retry"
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
    }

    enum ShowDetail {
        static let screen = "show-detail.screen"
        static let share = "show-detail.share"
        static let rating = "show-detail.rating"
        static let nowWatching = "show-detail.now-watching"
        static let watchlist = "show-detail.watchlist"
        static let lists = "show-detail.lists"
        static let episodesPane = "show-detail.episodes-pane"
        static let progress = "show-detail.progress"
        static let markAll = "show-detail.mark-all"
        static let nextUp = "show-detail.next-up"
        static let logRewatch = "show-detail.log-rewatch"
        static let streaming = "show-detail.streaming"
        static let watchOn = "show-detail.watch-on"
        static let markNextUp = "show-detail.mark-next-up"
        static let seasonPicker = "show-detail.season-picker"
        static let seasonMenu = "show-detail.season-menu"
        static let seasonRating = "show-detail.season-rating"
        static let newList = "show-detail.new-list"
        static let retry = "show-detail.retry"
        static let retryParts = "show-detail.retry-parts"
        static let retrySeason = "show-detail.retry-season"
        static let retryLists = "show-detail.retry-lists"
        static let retryProviders = "show-detail.retry-providers"
        static let catchUp = "show-detail.catch-up"
        static let catchUpText = "show-detail.catch-up-text"
        static let catchUpAgain = "show-detail.catch-up-again"

        static let episodeSheet = "show-detail.episode-sheet"
        static let revealSynopsis = "show-detail.episode-sheet.reveal"
        static let episodeMark = "show-detail.episode-mark"
        static let episodeDate = "show-detail.episode-date"
        static let episodeGroup = "show-detail.episode-group"
        static let retryEpisodeGroup = "show-detail.retry-episode-group"
        static let rewatch = "show-detail.rewatch"
        static let groupScore = "show-detail.group-score"
        static let memberRatings = "show-detail.member-ratings"
        static let friendsWhoRated = "show-detail.friends-who-rated"
        static let estimatedRating = "show-detail.estimated-rating"
        static let seasonGroupRating = "show-detail.season-group-rating"
        static let genres = "show-detail.genres"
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
    }

    enum WatchDate {
        static let save = "watch-date.save"
    }

    enum Undo {
        static let toast = "undo.toast"
        static let button = "undo.button"
    }

    enum Recap {
        static let open = "recap.open"
        static let screen = "recap.screen"
        static let close = "recap.close"
        static let share = "recap.share"
        static let shareYear = "recap.share-year"
        static let startOver = "recap.start-over"

        /// One page of the review, such as `recap.page.months`.
        static func page(_ chapter: String) -> String {
            "recap.page.\(chapter)"
        }
    }

    enum Members {
        static let screen = "members.screen"
        static let retry = "members.retry"

        /// The Follow button of one member's row, such as `members.follow.ada`.
        static func follow(_ username: String) -> String {
            "members.follow.\(username)"
        }

        /// One member's row, which opens their profile, such as `members.row.ada`.
        static func row(_ username: String) -> String {
            "members.row.\(username)"
        }
    }

    enum AccountError {
        static let retry = "account-error.retry"
        static let signOut = "account-error.sign-out"
    }

    enum Settings {
        static let screen = "settings.screen"
        /// One of the appearance choices, such as `settings.appearance.dark`.
        static func appearance(_ choice: String) -> String {
            "settings.appearance.\(choice)"
        }
        static let appLock = "settings.app-lock"
        static let notifications = "settings.notifications"
        static let signOut = "settings.sign-out"
        static let addPasskey = "settings.add-passkey"
        static let deleteAccount = "settings.delete-account"
        static let confirmDelete = "settings.confirm-delete"
        static let whatsNew = "settings.whats-new"
        static let whatsNewContinue = "settings.whats-new.continue"
        static let credits = "settings.credits"
        static let hideSpoilers = "settings.hide-spoilers"
        static let reportProblem = "settings.report-problem"
        static let reportOnShake = "settings.report-on-shake"
        static let reportSheet = "settings.report.sheet"
        static let reportTitle = "settings.report.title"
        static let reportDetails = "settings.report.details"
        static let reportSend = "settings.report.send"
        static let reportDiscard = "settings.report.discard"
        static let reportCancel = "settings.report.cancel"
        static let reportLink = "settings.report.link"
        static let blockedMembers = "settings.blocked-members"
        static let terms = "settings.terms"
        static let privacy = "settings.privacy"
        static let contact = "settings.contact"
        static let acknowledgements = "settings.acknowledgements"
    }

    enum BlockedMembers {
        static let screen = "blocked-members.screen"
        static let retry = "blocked-members.retry"
        /// One blocked member's row, by username.
        static func member(_ username: String) -> String {
            "blocked-members.member.\(username)"
        }
    }

    enum Watchlist {
        static let screen = "watchlist.screen"

        /// One show's poster in the watchlist grid, by TMDB ID.
        static func show(_ showID: Int) -> String {
            "watchlist.show.\(showID)"
        }
    }

    enum Notifications {
        static let bell = "notifications.bell"
        static let list = "notifications.list"
        static let retry = "notifications.retry"
        static let confirmClear = "notifications.confirm-clear"

        /// One notification in the list, by its ID.
        static func row(_ id: UUID) -> String {
            "notifications.row.\(id.uuidString)"
        }
    }

    enum Lock {
        static let title = "lock.title"
        static let unlock = "lock.unlock"
    }
}
