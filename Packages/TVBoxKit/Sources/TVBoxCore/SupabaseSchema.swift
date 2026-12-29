import Foundation
import Supabase

/// Table, RPC, Edge Function, and column names of the shared Supabase project.
public nonisolated enum SupabaseSchema {
    public enum Table {
        public static let users = "users"
        public static let userPrivateProfile = "user_private_profile"
    }

    public enum RPC {
        public static let currentAppUserID = "current_app_user_id"
        public static let claimAccountByEmail = "claim_account_by_email"
        public static let usernameAvailable = "username_available"
        public static let myPasskeys = "my_passkeys"
        public static let removePasskey = "remove_passkey"
        public static let myLogins = "my_logins"
    }

    public enum EdgeFunction {
        public static let passkeyLoginOptions = "passkey-login-options"
        public static let passkeyLoginVerify = "passkey-login-verify"
        public static let linkAccount = "link-account"
        public static let passkeyRegisterOptions = "passkey-register-options"
        public static let passkeyRegisterVerify = "passkey-register-verify"
        public static let deleteAccount = "delete-account"
        public static let reportBug = "report-bug"
        public static let appAttest = "app-attest"
    }

    public enum Column {
        public static let id = "id"
        public static let email = "email"
        public static let username = "username"
        public static let firstName = "first_name"
        public static let lastName = "last_name"
        public static let fullName = "full_name"
        public static let preferredName = "preferred_name"
        public static let avatarPath = "avatar_path"
        public static let createdAt = "created_at"
        public static let profileCompletedAt = "profile_completed_at"
        public static let userID = "user_id"
        public static let dateOfBirth = "date_of_birth"
        public static let candidate = "candidate"
        public static let passkey = "p_passkey"
        public static let secondaryAccessToken = "secondary_access_token"

        public static let userSelectList = [
            id, username, firstName, lastName, preferredName, avatarPath, createdAt, profileCompletedAt
        ].joined(separator: ",")
    }

    public static let uniqueViolationCode = "23505"
    /// What the database answers once a member has done something more often than a day allows.
    static let dailyLimitCode = "53400"
    /// The hint on the database's refusal of an account that didn't prove it comes from the real app.
    public static let appCheckHint = "app_check"
}

public nonisolated extension SupabaseSchema {
    /// The message the database turns a name or list name down with when it holds a slur or an explicit word.
    static let objectionableText = "objectionable_text"

    /// True when the database refused a save because someone else has the username.
    static func isTaken(_ error: any Error) -> Bool {
        (error as? PostgrestError)?.code == uniqueViolationCode
    }

    /// True when the database refused a save until tomorrow.
    static func isOverDailyLimit(_ error: any Error) -> Bool {
        (error as? PostgrestError)?.code == dailyLimitCode
    }

    /// True when the database refused a save for its wording.
    static func isObjectionable(_ error: any Error) -> Bool {
        (error as? PostgrestError)?.message == objectionableText
    }
}
