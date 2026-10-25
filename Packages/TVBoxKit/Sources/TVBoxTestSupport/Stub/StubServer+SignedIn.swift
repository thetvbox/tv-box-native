import Foundation
import Supabase

public extension StubServer {
    /// A server plus a client that is already signed in through a stubbed one-time-code verification.
    static func signedIn(
        email: String? = StubJSON.email,
        metadata: String = "{}",
        handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) async throws -> (server: StubServer, client: SupabaseClient) {
        let server = StubServer { request in
            request.path == StubConstants.verifyPath ? .json(StubJSON.session(email: email, metadata: metadata)) : try handler(request)
        }
        let client = server.makeClient()
        _ = try await client.auth.verifyOTP(email: StubJSON.email, token: StubConstants.otpCode, type: .email)
        return (server, client)
    }
}
