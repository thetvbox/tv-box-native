import Foundation
import Supabase

public extension StubServer {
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
