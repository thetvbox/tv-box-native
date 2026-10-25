import Foundation

/// Sizing and motion values for the auth screens.
enum AuthViewConstants {
    static let heroBadgeSize: CGFloat = 84
    static let heroBadgeIconSize: CGFloat = 34
    static let heroGlowRadius: CGFloat = 24
    static let heroGlowMinOpacity = 0.35
    static let heroGlowMaxOpacity = 0.75
    static let heroGlowAnimationDuration = 2.2

    enum GlassID {
        static let apple = "apple"
        static let passkey = "passkey"
        static let emailField = "email-field"
        static let emailSubmit = "email-submit"
        static let codeField = "code-field"
    }
}
