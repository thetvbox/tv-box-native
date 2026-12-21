import Foundation
import Testing
import TVBoxData
@testable import TVBoxNotifications
import TVBoxTestSupport

@MainActor
struct WeeklyDigestTests {
    private let userID = DataFixtures.userID

    @Test func theDigestIsOnUntilTheMemberHasAnOptOutRow() async throws {
        let none = StubServer { _ in .page([], total: 0) }
        #expect(try await SupabaseWeeklyDigestBackend(client: none.makeClient()).isOn(userID: userID))
        let request = try #require(none.requests.first)
        #expect(request.path == "/rest/v1/weekly_digest_opt_outs")
        #expect(request.query.contains("user_id=eq.\(userID.uuidString)"))

        let one = StubServer { _ in .page([], total: 1) }
        #expect(try await SupabaseWeeklyDigestBackend(client: one.makeClient()).isOn(userID: userID) == false)
    }

    @Test func turningItOffAddsTheRowAndOnTakesItAway() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabaseWeeklyDigestBackend(client: server.makeClient())

        try await backend.set(on: false, userID: userID)
        try await backend.set(on: true, userID: userID)

        #expect(server.requests.map(\.method) == ["POST", "DELETE"])
        #expect(server.requests[0].body.lowercased().contains(userID.uuidString.lowercased()))
        #expect(server.requests[0].decodedQuery.contains("on_conflict=user_id"))
        #expect(server.requests[1].query.contains("user_id=eq.\(userID.uuidString)"))
    }

    @Test func theSwitchFlipsAtOnceAndFlipsBackWhenSavingFails() async {
        let model = WeeklyDigestModel(backend: OfflineWeeklyDigestBackend())
        await model.load(userID: userID)
        #expect(model.isOn)
        await model.set(false, userID: userID)
        #expect(!model.isOn)
        await model.load(userID: userID)
        #expect(!model.isOn)

        let failing = WeeklyDigestModel(backend: SupabaseWeeklyDigestBackend(client: StubServer { _ in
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

    @Test func theDigestPushIsRecognizedSoItOpensActivity() {
        #expect(NotificationPayload(userInfo: NotificationPayload.weeklyDigestUserInfo).isWeeklyDigest)
        #expect(!NotificationPayload(userInfo: ["type": "show_rated"]).isWeeklyDigest)
    }
}
