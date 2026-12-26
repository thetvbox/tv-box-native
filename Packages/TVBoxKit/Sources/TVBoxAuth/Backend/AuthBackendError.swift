import Foundation

nonisolated enum AuthBackendError: LocalizedError, Equatable {
    case notConfigured
    case usernameTaken
    case emailAlreadyRegistered
    case invalidUsername
    case invalidCode
    case alreadySignedInWithEmail
    case noAccountWithEmail
    case appNotConfirmed

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            String(localized: "Sign-in isn't set up yet.", bundle: .module)
        case .usernameTaken:
            String(localized: "That username is taken. Try another.", bundle: .module)
        case .emailAlreadyRegistered:
            String(
                localized: "An account with this email already exists. Choose “I Already Have an Account” to link it.",
                bundle: .module
            )
        case .invalidUsername:
            String(localized: "Usernames are 3–20 letters, numbers, or underscores.", bundle: .module)
        case .invalidCode:
            String(localized: "That code didn't work. Check it and try again.", bundle: .module)
        case .alreadySignedInWithEmail:
            String(
                localized: "You're signed in with this email, and it has no account yet. Go back and create one.",
                bundle: .module
            )
        case .noAccountWithEmail:
            String(localized: "No account uses this email. Try another, or go back and create one.", bundle: .module)
        case .appNotConfirmed:
            String(
                localized: "We couldn't confirm with Apple that this is TV Box. Check your connection and try again.",
                bundle: .module
            )
        }
    }
}
