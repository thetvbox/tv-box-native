import Foundation
import Testing
import TVBoxCore
import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct SupabaseProfileBackendTests {
    private let userID = StubJSON.userID
    private let updatedRow = StubResponse.json(#"[{"id":"\#(StubJSON.userID.uuidString)"}]"#)

    private func makeBackend(answering response: StubResponse) -> (SupabaseProfileBackend, StubServer) {
        let server = StubServer { _ in response }
        return (SupabaseProfileBackend(client: server.makeClient()), server)
    }

    @Test func savingTheNameUpdatesTheUserRow() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.saveName(userID: userID, firstName: "Ada", lastName: "Lovelace")

        let request = try #require(server.requests.first)
        #expect(request.method == "PATCH")
        #expect(request.path == "/rest/v1/users")
        #expect(request.query.contains("id=eq.\(userID.uuidString)"))
        #expect(request.body.contains(#""full_name":"Ada Lovelace""#))
    }

    @Test func aSaveThatTouchesNoRowsFails() async {
        let (backend, _) = makeBackend(answering: .json("[]"))
        await #expect(throws: BackendError.self) {
            try await backend.saveName(userID: userID, firstName: "Ada", lastName: "Lovelace")
        }
    }

    @Test func savingTheBirthdayUpsertsThePrivateProfile() async throws {
        let (backend, server) = makeBackend(answering: .empty(status: 201))
        try await backend.saveBirthday(userID: userID, date: Date(timeIntervalSince1970: 0))

        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.path == "/rest/v1/user_private_profile")
        #expect(request.query.contains("on_conflict=user_id"))
        #expect(request.body.contains(#""date_of_birth""#))
    }

    @Test func savingADisplayNameWritesIt() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.saveDisplayName(userID: userID, displayName: "Ada")
        #expect(server.requests.first?.body.contains(#""preferred_name":"Ada""#) == true)
    }

    @Test func clearingTheDisplayNameWritesNull() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.saveDisplayName(userID: userID, displayName: nil)
        #expect(server.requests.first?.body.contains(#""preferred_name":null"#) == true)
    }

    @Test func completingTheProfileStampsTheCompletionTime() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.completeProfile(userID: userID)
        #expect(server.requests.first?.body.contains(#""profile_completed_at""#) == true)
    }

    @Test func backendFailuresAreThrown() async {
        let (backend, _) = makeBackend(answering: .json(#"{"message":"boom"}"#, status: 500))
        await #expect(throws: (any Error).self) {
            try await backend.completeProfile(userID: userID)
        }
    }
}
