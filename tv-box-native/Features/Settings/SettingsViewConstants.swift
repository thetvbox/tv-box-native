import Foundation

/// Keys, sizes, and symbols of the Settings screen.
enum SettingsViewConstants {
    static let versionKey = "CFBundleShortVersionString"
    static let monogramSize: CGFloat = 60
    static let monogramMinimumScale = 0.5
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
    static let selected = "checkmark.circle.fill"
    static let unselected = "circle"
}
