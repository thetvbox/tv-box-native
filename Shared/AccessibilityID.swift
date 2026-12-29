import Foundation

/// Accessibility identifiers shared by the app views and the UI tests.
enum AccessibilityID {
    static let browser = "in-app-browser"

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
        static let birthday = "form.birthday"
        static let submit = "form.submit"
    }

    enum AccountSetup {
        static let link = "account-setup.link"
        static let cancel = "account-setup.cancel"
        static let signedInAs = "account-setup.signed-in-as"
        static let usernameField = "account-setup.username-field"
        static let usernameAvailable = "account-setup.username-available"
        static let usernameTaken = "account-setup.username-taken"
        static let alternative = "account-setup.alternative"
    }

    enum Onboarding {
        static let title = "onboarding.title"
    }

    enum Home {
        static let screen = "home.screen"
        static let continueWatching = "home.continue-watching"
        static let airingSoon = "home.airing-soon"
        /// A show in Airing Soon that has an episode waiting in Continue Watching too.
        static func addToCalendar(_ showID: Int) -> String {
            "home.add-to-calendar.\(showID)"
        }

        static func airing(_ showID: Int) -> String {
            "home.airing.\(showID)"
        }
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
        static let importHistory = "home.import-history"
        static let firstShows = "home.first-shows"
        static let retryFirstShows = "home.first-shows.retry"

        /// The button that starts one of the popular shows on an empty Home.
        static func startShow(_ showID: Int) -> String {
            "home.start.\(showID)"
        }

        static let retry = "home.retry"

        /// One show's tile on Home, such as `home.card.136315`.
        static func card(_ showID: Int) -> String {
            "home.card.\(showID)"
        }

    }

    enum Visitor {
        static let sheet = "visitor.sign-in"
        static let close = "visitor.sign-in.close"
        static let signIn = "visitor.sign-in.open"
        static let signInBar = "visitor.sign-in.bar"
    }

    enum FirstPicks {
        static let screen = "first-picks.screen"
        static let skip = "first-picks.skip"
        static let importHistory = "first-picks.import"
        static let pasteInvite = "first-picks.paste-invite"
        static let invitedBy = "first-picks.invited-by"
        static let retry = "first-picks.retry"

        static func show(_ showID: Int) -> String {
            "first-picks.show.\(showID)"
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
        static let locked = "member-profile.locked"
        static let share = "member-profile.share"
        static let retry = "member-profile.retry"
        static let confirmBlock = "member-profile.confirm-block"
        static let unblock = "member-profile.unblock"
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

    enum WatchDate {
        static let save = "watch-date.save"
    }

    enum Undo {
        static let toast = "undo.toast"
        static let button = "undo.button"
    }

    enum Recap {
        static let open = "recap.open"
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
        static let invite = "members.invite"
        static let shareLink = "members.share-link"
        static let code = "members.code"
        static let requests = "members.requests"
        static let requestsScreen = "members.requests.screen"
        static let confirmUnfollow = "members.confirm-unfollow"
        static let confirmRemove = "members.confirm-remove"

        /// Accept beside someone's request, such as `members.accept.ada`.
        static func accept(_ username: String) -> String {
            "members.accept.\(username)"
        }

        /// Decline beside someone's request, such as `members.decline.ada`.
        static func decline(_ username: String) -> String {
            "members.decline.\(username)"
        }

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

    enum Picture {
        static let change = "picture.change"
        static let stage = "picture.stage"
        static let photos = "picture.photos"
        static let camera = "picture.camera"
        static let memoji = "picture.memoji"
        static let create = "picture.create"
        static let initials = "picture.initials"
        static let save = "picture.save"
    }

    enum EditProfile {
        static let first = "edit-profile.first"
        static let last = "edit-profile.last"
        static let username = "edit-profile.username"
        static let display = "edit-profile.display"
        static let save = "edit-profile.save"
        static let cancel = "edit-profile.cancel"
        static let discard = "edit-profile.discard"
    }

    enum Passkeys {
        static let add = "passkeys.add"
        static let remove = "passkeys.remove"
        static let confirmRemove = "passkeys.confirm-remove"
        static let retry = "passkeys.retry"
    }

    enum Settings {
        static let editProfile = "settings.edit-profile"
        static let passkeys = "settings.passkeys"
        static let notificationsPage = "settings.notifications-page"
        static let yearInReview = "settings.year-in-review"
        static let newEpisodes = "settings.new-episodes"
        static let newEpisodesTime = "settings.new-episodes.time"
        static let weeklyDigest = "settings.weekly-digest"
        static let reactionPushes = "settings.reaction-pushes"
        /// One of the appearance choices, such as `settings.appearance.dark`.
        static func appearance(_ choice: String) -> String {
            "settings.appearance.\(choice)"
        }
        static let appLock = "settings.app-lock"
        static let notifications = "settings.notifications"
        static let signOut = "settings.sign-out"
        static let deleteAccount = "settings.delete-account"
        static let confirmDelete = "settings.confirm-delete"
        static let whatsNew = "settings.whats-new"
        static let whatsNewContinue = "settings.whats-new.continue"
        static let credits = "settings.credits"
        static let rate = "settings.rate"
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
        static let sharing = "settings.sharing"
        static let approvedOnly = "settings.sharing.approved"
        static let anyone = "settings.sharing.anyone"
        static let confirmAnyone = "settings.sharing.confirm-anyone"
        static let findable = "settings.sharing.findable"
        static let retrySharing = "settings.sharing.retry"
        static let terms = "settings.terms"
        static let privacy = "settings.privacy"
        static let contact = "settings.contact"
        static let acknowledgements = "settings.acknowledgements"
    }

    enum BlockedMembers {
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
