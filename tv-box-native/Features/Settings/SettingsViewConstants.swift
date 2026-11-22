import Foundation

/// Keys, sizes, and symbols of the Settings screen.
enum SettingsViewConstants {
    static let versionKey = "CFBundleShortVersionString"
    static let monogramSize: CGFloat = 60
    static let progressCornerRadius: CGFloat = 20
    static let passkeySymbol = "person.badge.key"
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
    static let tmdbURL = URL(string: "https://www.themoviedb.org/")
    static let tvmazeURL = URL(string: "https://www.tvmaze.com/")
    static let omdbURL = URL(string: "https://www.omdbapi.com/")
    static let justWatchURL = URL(string: "https://www.justwatch.com/")
    static let externalLink = "arrow.up.forward.square"
    static let selected = "checkmark.circle.fill"
    static let reportSymbol = "exclamationmark.bubble"
    static let reportSentSymbol = "checkmark.bubble.fill"
    static let sendSymbol = "paperplane.fill"
    static let spoilerSymbol = "eye.slash"
    static let shakeSymbol = "iphone.gen3.radiowaves.left.and.right"
    static let reportMinimumLines = 4
    static let reportMaximumLines = 12
    static let shakeNotification = "com.thetvbox.ios.deviceDidShake"
    static let unselected = "circle"
}
