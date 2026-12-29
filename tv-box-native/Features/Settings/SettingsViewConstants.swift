import Foundation

/// Keys, sizes, and symbols of the Settings screen.
enum SettingsViewConstants {
    static let versionKey = "CFBundleShortVersionString"
    static let monogramSize: CGFloat = 60
    static let passkeySymbolSize: CGFloat = 52
    static let progressCornerRadius: CGFloat = 20
    static let thumbnailWidth: CGFloat = 64
    static let thumbnailHalfWidth: CGFloat = 32
    static let thumbnailHeight: CGFloat = 112
    static let thumbnailCornerRadius: CGFloat = 12
    static let thumbnailLineHeight: CGFloat = 6
    static let thumbnailLineLong: CGFloat = 40
    static let thumbnailLineShort: CGFloat = 28
    static let thumbnailLineMedium: CGFloat = 34
    static let thumbnailLineWidths = [thumbnailLineLong, thumbnailLineShort, thumbnailLineMedium]
    static let selectedBorder: CGFloat = 3
    static let darkLineOpacity = 0.35
    static let lightLineOpacity = 0.2
    static let featureSymbolWidth: CGFloat = 44
    static let selected = "checkmark.circle.fill"
    static let checked = "checkmark"
    static let reportSentSymbol = "checkmark.bubble.fill"
    static let sendSymbol = "paperplane.fill"
    static let reportMinimumLines = 4
    static let reportMaximumLines = 12
    static let shakeNotification = "com.thetvbox.ios.deviceDidShake"
    static let unselected = "circle"

    /// Each setting's symbol, filled so it reads in white on its tile.
    enum Symbol {
        static let passkey = "person.badge.key.fill"
        static let apple = "apple.logo"
        static let remove = "trash"
        static let spoiler = "eye.slash.fill"
        static let yearInReview = "calendar"
        static let importHistory = "square.and.arrow.down.fill"
        static let blocked = "hand.raised.fill"
        static let sharing = "person.2.fill"
        static let findable = "magnifyingglass"
        static let noBlocked = "hand.raised"
        static let notifications = "bell.badge.fill"
        static let turnOn = "bell.fill"
        static let system = "gear"
        static let newEpisodes = "tv.fill"
        static let alertTime = "clock.fill"
        static let recap = "newspaper.fill"
        static let reactions = "heart.fill"
        static let report = "exclamationmark.bubble.fill"
        static let shake = "iphone.gen3.radiowaves.left.and.right"
        static let whatsNew = "sparkles"
        static let credits = "film.fill"
        static let rate = "star.fill"
        static let terms = "doc.text.fill"
        static let privacy = "lock.shield.fill"
        static let contact = "envelope.fill"
        static let version = "info"
    }
}
