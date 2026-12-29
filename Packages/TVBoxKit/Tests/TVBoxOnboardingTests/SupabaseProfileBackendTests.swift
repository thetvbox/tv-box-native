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
        try await backend.saveNames(userID: userID, names: ProfileNames(first: "Ada", last: "Lovelace"), username: nil)

        let request = try #require(server.requests.first)
        #expect(request.method == "PATCH")
        #expect(request.path == "/rest/v1/users")
        #expect(request.query.contains("id=eq.\(userID.uuidString)"))
        #expect(request.body.contains(#""full_name":"Ada Lovelace""#))
        #expect(!request.body.contains("username"), "a username that stayed the same isn't sent")
    }

    @Test func aNewUsernameIsSavedWithTheNames() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.saveNames(userID: userID, names: .none, username: "ada_l")
        #expect(server.requests.count == 1)
        #expect(server.requests.first?.body.contains(#""username":"ada_l""#) == true)
    }

    @Test func aSaveThatTouchesNoRowsFails() async {
        let (backend, _) = makeBackend(answering: .json("[]"))
        await #expect(throws: BackendError.self) {
            try await backend.saveNames(userID: userID, names: ProfileNames(first: "Ada", last: "Lovelace"), username: nil)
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

    @Test func aDisplayNameIsWrittenAndNamesTakenAwayAreCleared() async throws {
        let (backend, server) = makeBackend(answering: updatedRow)
        try await backend.saveNames(userID: userID, names: ProfileNames(first: nil, last: nil, display: "Ada"), username: nil)
        let body = try #require(server.requests.first?.body)
        #expect(body.contains(#""preferred_name":"Ada""#))
        for column in ["first_name", "last_name", "full_name"] { #expect(body.contains(#""\#(column)":null"#)) }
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
