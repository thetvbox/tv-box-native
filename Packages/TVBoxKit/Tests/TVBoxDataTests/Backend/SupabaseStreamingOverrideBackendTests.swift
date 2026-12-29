import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabaseStreamingOverrideBackendTests {
    private let userID = DataFixtures.userID

    private func makeBackend(
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (SupabaseStreamingOverrideBackend, StubServer) {
        StubServer.backend(SupabaseStreamingOverrideBackend.init(client:), answering: handler)
    }

    private nonisolated func overrideJSON(show: Int, provider: String = "Netflix") -> String {
        DataFixtures.json(DataFixtures.overrideFields(show: show, provider: provider))
    }

    @Test func fetchingOneReturnsTheOverrideOrNil() async throws {
        let (found, server) = makeBackend { _ in .json("[\(self.overrideJSON(show: 3))]") }
        #expect(try await found.fetch(showID: 3)?.providerName == "Netflix")
        #expect(server.requests.first?.query.contains("show_id=eq.3") == true)

        let (missing, _) = makeBackend { _ in .noRows }
        #expect(try await missing.fetch(showID: 3) == nil)
    }

    @Test func fetchingAllKeysTheChoicesByShowKeepingTheFirstOfDuplicates() async throws {
        let rows = [overrideJSON(show: 1), overrideJSON(show: 2, provider: "Hulu"), overrideJSON(show: 1, provider: "Max")]
        let (backend, server) = makeBackend { _ in .json("[\(rows.joined(separator: ","))]") }
        let overrides = try await backend.fetchChoices()

        #expect(overrides.mapValues(\.providerName) == [1: "Netflix", 2: "Hulu"])
        #expect(server.requests.map(\.path) == ["/rest/v1/streaming_choices"])
    }

    @Test func settingUpsertsTheChosenProvider() async throws {
        let (backend, server) = makeBackend { _ in .json(self.overrideJSON(show: 3, provider: "Max")) }
        let stored = try await backend.set(showID: 3, provider: ProviderChoice(id: 9, name: "Max", logoPath: "/max.jpg"), memberID: userID)

        #expect(stored.providerName == "Max")
        let request = try #require(server.requests.first)
        #expect(request.path == "/rest/v1/streaming_choices")
        #expect(request.method == "POST")
        #expect(request.decodedQuery.contains("on_conflict=user_id,show_id"))
        #expect(request.body.contains(#""provider_name":"Max""#))
        #expect(request.body.contains(#""provider_id":9"#))
        #expect(request.body.contains(#""user_id":"#))
    }

    @Test func clearingDeletesTheShowsOverride() async throws {
        let (backend, server) = makeBackend { _ in .empty(status: 204) }
        try await backend.clear(showID: 3)

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.query.contains("show_id=eq.3"))
    }

    @Test func settingAProviderWithoutAnIDOrLogoClearsTheOldOnes() async throws {
        let (backend, server) = makeBackend { _ in .json(self.overrideJSON(show: 3, provider: "Local TV")) }

        _ = try await backend.set(showID: 3, provider: ProviderChoice(id: nil, name: "Local TV", logoPath: nil), memberID: userID)

        let body = try #require(server.requests.first?.body)
        #expect(body.contains(#""provider_id":null"#))
        #expect(body.contains(#""provider_logo_path":null"#))
    }

    @Test func aServerErrorSurfaces() async {
        let (backend, _) = makeBackend(StubServer.failure)
        await #expect(throws: (any Error).self) { try await backend.fetch(showID: 3) }
        await #expect(throws: (any Error).self) { try await backend.fetchChoices() }
    }
}
