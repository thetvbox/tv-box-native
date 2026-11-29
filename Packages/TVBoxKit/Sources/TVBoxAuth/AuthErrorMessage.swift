import Foundation
import Supabase
import TVBoxCore

/// What to tell someone when signing in goes wrong, in place of Supabase's own wording.
nonisolated enum AuthErrorMessage {
    static func message(for error: any Error) -> String {
        if let error = error as? AuthError, let message = message(for: error.errorCode) {
            return message
        }
        if let error = error as? URLError, AuthConstants.offlineCodes.contains(error.code) {
            return String(localized: "You're offline. Check your connection and try again.", bundle: .module)
        }
        if SupabaseSchema.isObjectionable(error) {
            return String(localized: "That username isn't allowed. Try another.", bundle: .module)
        }
        return error.localizedDescription
    }

    private static func message(for code: ErrorCode) -> String? {
        switch code {
        case .otpExpired:
            // Supabase answers this for a mistyped code too, so the message covers both.
            String(localized: "That code is wrong or has expired. Check it, or send a new one.", bundle: .module)
        case .overEmailSendRateLimit, .overRequestRateLimit:
            String(localized: "Too many tries. Wait a minute, then try again.", bundle: .module)
        case .signupDisabled, .otpDisabled, .emailProviderDisabled:
            String(localized: "There's no TV Box sign-in for that email yet. Ask the group for an invite.", bundle: .module)
        case .validationFailed:
            String(localized: "Check the email address and try again.", bundle: .module)
        case .userBanned:
            String(localized: "This account can't sign in.", bundle: .module)
        default:
            nil
        }
    }
}
