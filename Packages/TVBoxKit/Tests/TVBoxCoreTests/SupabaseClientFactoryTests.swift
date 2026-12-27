import Foundation
import Testing
import TVBoxCore
import TVBoxTestSupport

struct SupabaseClientFactoryTests {
    @Test func bothClientsSendRequestsToTheConfiguredProject() async throws {
        let server = StubServer { _ in .json("true") }
        let factory = SupabaseClientFactory(url: server.url, key: "key", session: server.session)

        try await factory.makeClient().rpc("ping").execute()
        try await factory.makeEphemeralClient().rpc("ping").execute()

        #expect(server.requests.map(\.path) == ["/rest/v1/rpc/ping", "/rest/v1/rpc/ping"])
        #expect(server.requests.allSatisfy { $0.headers["x-tvbox-notices"] == "2" }, "so the server sends every kind of notification")
    }
}
