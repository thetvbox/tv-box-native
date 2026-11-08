import Foundation

/// Sizing values and glass IDs of the auth screens.
enum AuthViewConstants {
    static let appMarkImage = "AppMark"
    static let appMarkSize: CGFloat = 96
    static let appMarkCornerRadius: CGFloat = 22
    static let appMarkShadowRadius: CGFloat = 12
    static let appMarkShadowOffset: CGFloat = 6

    enum GlassID {
        static let emailField = "email-field"
        static let emailSubmit = "email-submit"
        static let codeField = "code-field"
    }
}
