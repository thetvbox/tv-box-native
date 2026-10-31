import Foundation
import TVBoxCore

/// Ready-made JSON bodies for Supabase Auth and PostgREST answers.
public enum StubJSON {
    public static let userID = UUID(uuidString: "11111111-1111-1111-1111-111111111111") ?? UUID()
    public static let email = "ada@example.com"

    private static let tokenExpiry = 4_102_444_800
    private static let sessionLifetime = 3_600
    private static let timestamp = "2026-01-01T00:00:00Z"

    public static var accessToken: String {
        accessToken(subject: userID)
    }

    /// A signed-looking token for another login, so tests can tell two sessions apart.
    public static func accessToken(subject: UUID) -> String {
        let header = Data(#"{"alg":"HS256","typ":"JWT"}"#.utf8).base64URLEncodedString
        let payload = Data(#"{"sub":"\#(subject.uuidString)","exp":\#(tokenExpiry)}"#.utf8).base64URLEncodedString
        return "\(header).\(payload).signature"
    }

    public static func user(email: String? = StubJSON.email, metadata: String = "{}") -> String {
        let emailField = email.map { #""email":"\#($0)","# } ?? ""
        return #"{"id":"\#(userID.uuidString)","aud":"authenticated","role":"authenticated",\#(emailField)"#
            + #""app_metadata":{},"user_metadata":\#(metadata),"created_at":"\#(timestamp)","updated_at":"\#(timestamp)"}"#
    }

    public static func session(
        email: String? = StubJSON.email,
        metadata: String = "{}",
        accessToken: String = StubJSON.accessToken
    ) -> String {
        #"{"access_token":"\#(accessToken)","token_type":"bearer","expires_in":\#(sessionLifetime),"expires_at":\#(tokenExpiry),"#
            + #""refresh_token":"refresh","user":\#(user(email: email, metadata: metadata))}"#
    }

    public static func appUser(username: String = "ada") -> String {
        #"{"id":"\#(userID.uuidString)","email":"\#(email)","username":"\#(username)","first_name":"Ada","last_name":"Lovelace","#
            + #""preferred_name":null,"avatar_path":null,"created_at":"\#(timestamp)","profile_completed_at":"\#(timestamp)"}"#
    }

    public static func userIDValue(_ id: UUID? = userID) -> String {
        id.map { #""\#($0.uuidString)""# } ?? "null"
    }
}
