import Foundation
import Supabase
import TVBoxCore

/// What to tell someone when signing in goes wrong, in place of Supabase's own wording.
nonisolated enum AuthErrorMessage {
    static func message(for error: any Error) -> String {
        if let error = error as? AuthError, let message = message(for: error.errorCode) {
            return message
        }
        if let message = OfflineMessage.text(for: error) { return message }
        if SupabaseSchema.isObjectionable(error) {
            return String(localized: "That username isn't allowed. Try another.", bundle: .module)
        }
        return error.localizedDescription
    }

    /// When iOS itself couldn't sign someone in: the other ways to, in place of its technical words.
    static func systemFailure(of method: SignInMethod) -> String {
        switch method {
        case .passkey: String(localized: "Couldn't use a passkey right now. Continue with Apple or email instead.", bundle: .module)
        case .apple, .email: String(localized: "Couldn't sign in with Apple right now. Try again, or continue with email.", bundle: .module)
        }
    }

    private static func message(for code: ErrorCode) -> String? {
        switch code {
        case .otpExpired:
            // Supabase answers this for a mistyped code too, so the message covers both.
            String(localized: "That code is wrong or has expired. Check it, or send a new one.", bundle: .module)
        case .overEmailSendRateLimit, .overRequestRateLimit:
            String(localized: "Too many tries. Wait a minute, then try again.", bundle: .module)
        case .signupDisabled, .otpDisabled, .emailProviderDisabled:
            String(localized: "Email sign-in isn't available right now. Try Sign in with Apple.", bundle: .module)
        case .validationFailed:
            String(localized: "Check the email address and try again.", bundle: .module)
        case .userBanned:
            String(localized: "This account can't sign in.", bundle: .module)
        default:
            nil
        }
    }
}
