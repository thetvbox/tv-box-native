import Foundation
import TVBoxCore

/// Validation rules and tunables scoped to the Auth feature.
public nonisolated enum AuthConstants {
    public static let otpLength = 6
    static let appleNonceLength = 32
    public static let usernameCheckDebounce: Duration = .milliseconds(usernameCheckDebounceMilliseconds)
    private static let usernameCheckDebounceMilliseconds = 350

    public static let relyingPartyID = "thetvbox.github.io"
    static let publicKeyCredentialType = "public-key"
    static let platformAttachment = "platform"
    static let passkeyTransports = ["internal", "hybrid"]
    static let deleteConfirmation = "DELETE"
    /// The addresses Apple makes up for people who hide their own.
    static let appleRelayDomain = "@privaterelay.appleid.com"
    static let offlineValidCode = "123456"
    static let offlineIssueURL = URL(string: "https://github.com/thetvbox/thetvbox.github.io/issues/1")
    static let reportPage = "iOS app"
    static let reportTitleLimit = 200
    static let reportDescriptionLimit = 4_000
    static let offlineTakenUsername = "taken"
    static let offlinePasskeyAge: TimeInterval = 3_456_000
    static let hasHadMemberKey = "auth.hasHadMember"

    nonisolated enum AppCheck {
        /// How long making an account waits for Apple and the server to agree that this is the real app.
        static let limit = Duration.seconds(limitSeconds)
        private static let limitSeconds = 15
        static let confirmedLoginKey = "auth.confirmedLogin"
        static let logSubsystem = "com.thetvbox.ios.auth"
        static let logCategory = "app-check"
    }

    private static var emailPattern: Regex<Substring> { /^\S+@\S+\.\S+$/ }
    private static var usernamePattern: Regex<Substring> { /^[a-zA-Z0-9_]{3,20}$/ }

    /// Keeps only digits, up to the code length, so pasted codes like "123 456" are accepted.
    public static func sanitizedCode(_ value: String) -> String {
        String(value.filter(\.isNumber).prefix(otpLength))
    }

    public static func isValidEmail(_ value: String) -> Bool {
        normalizedEmail(value).wholeMatch(of: emailPattern) != nil
    }

    /// The address without the spaces autofill and pasting leave around it, in lowercase, as accounts store it.
    public static func normalizedEmail(_ value: String) -> String {
        value.trimmed.lowercased()
    }

    public static func isValidUsername(_ value: String) -> Bool {
        value.wholeMatch(of: usernamePattern) != nil
    }
}
