import Foundation

nonisolated enum AuthBackendError: LocalizedError, Equatable {
    case notConfigured
    case usernameTaken
    case emailAlreadyRegistered
    case invalidUsername
    case missingEmail
    case invalidCode
    case invalidInvite

    var errorDescription: String? {
        switch self {
        case .notConfigured:
            String(localized: "Sign-in isn't set up yet.", bundle: .module)
        case .usernameTaken:
            String(localized: "That username is taken. Try another.", bundle: .module)
        case .emailAlreadyRegistered:
            String(
                localized: "An account with this email already exists. Choose “I already have an account” to link it.",
                bundle: .module
            )
        case .invalidUsername:
            String(localized: "Usernames are 3–20 letters, numbers, or underscores.", bundle: .module)
        case .missingEmail:
            String(localized: "Your sign-in didn't include an email address.", bundle: .module)
        case .invalidCode:
            String(localized: "That code didn't work. Check it and try again.", bundle: .module)
        case .invalidInvite:
            String(localized: "That invite code isn't right.", bundle: .module)
        }
    }
}
