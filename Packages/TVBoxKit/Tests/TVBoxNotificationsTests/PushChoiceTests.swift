import Foundation
import Testing
import TVBoxData
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct PushChoiceTests {
    private let userID = DataFixtures.userID

    @Test func theDigestIsOnUntilTheMemberHasAnOptOutRow() async throws {
        let none = StubServer { _ in .page([], total: 0) }
        #expect(try await SupabasePushChoiceBackend.weeklyDigest(client: none.makeClient()).isOn(userID: userID))
        let request = try #require(none.requests.first)
        #expect(request.path == "/rest/v1/weekly_digest_opt_outs")
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))

        let one = StubServer { _ in .page([], total: 1) }
        #expect(try await SupabasePushChoiceBackend.weeklyDigest(client: one.makeClient()).isOn(userID: userID) == false)
    }

    @Test func turningItOffAddsTheRowAndOnTakesItAway() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabasePushChoiceBackend.reactions(client: server.makeClient())

        try await backend.set(on: false, userID: userID)
        try await backend.set(on: true, userID: userID)

        #expect(server.requests.map(\.method) == ["POST", "DELETE"])
        #expect(server.requests.allSatisfy { $0.path == "/rest/v1/reaction_push_opt_outs" })
        #expect(server.requests[0].body.lowercased().contains(userID.uuidString.lowercased()))
        #expect(server.requests[0].decodedQuery.contains("on_conflict=user_id"))
        #expect(server.requests[1].query.contains("user_id=eq.\(userID.uuidString)"))
    }

    @Test func theSwitchFlipsAtOnceAndFlipsBackWhenSavingFails() async {
        let model = PushChoiceModel(backend: OfflinePushChoiceBackend())
        await model.load(userID: userID)
        #expect(model.isOn)
        await model.set(false, userID: userID)
        #expect(!model.isOn)
        await model.load(userID: userID)
        #expect(!model.isOn)

        let failing = PushChoiceModel(backend: SupabasePushChoiceBackend.weeklyDigest(client: StubServer { _ in
            .json(#"{"message":"nope"}"#, status: 500)
        }.makeClient()))
        await failing.load(userID: userID)
        #expect(failing.isOn)
        await failing.set(false, userID: userID)
        #expect(failing.isOn)
        #expect(failing.errorMessage != nil)
        failing.dismissError()
        #expect(failing.errorMessage == nil)
    }

    @Test func aFlipWhileTheChoiceIsStillBeingReadStays() async {
        let backend = SlowPushChoiceBackend()
        let model = PushChoiceModel(backend: backend)

        async let read: Void = model.load(userID: userID)
        await backend.gate.arrival()
        await model.set(false, userID: userID)
        await backend.gate.open()
        await read

        #expect(!model.isOn, "what was read is older than the flip")
    }

    @Test func theDigestAndReactionPushesOpenActivity() {
        #expect(NotificationPayload(userInfo: NotificationPayload.weeklyDigestUserInfo).opensActivity)
        #expect(NotificationPayload(userInfo: ["type": "reaction"]).opensActivity)
        #expect(!NotificationPayload(userInfo: ["type": "show_rated"]).opensActivity)
    }
}

/// Answers that the push is on, but only once the gate opens.
private struct SlowPushChoiceBackend: PushChoiceBackend {
    let gate = AsyncGate()

    func isOn(userID: UUID) async throws -> Bool {
        await gate.wait()
        return true
    }

    func set(on: Bool, userID: UUID) async throws {}
}
