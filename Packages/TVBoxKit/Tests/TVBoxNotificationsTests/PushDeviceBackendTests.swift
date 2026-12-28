import Foundation
import Testing
@testable import TVBoxNotifications
import TVBoxTestSupport

struct PushDeviceBackendTests {
    @Test func registeringCallsTheRPCWithTheTokenAndEnvironment() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabasePushDeviceBackend(client: server.makeClient())

        try await backend.register(token: "0aff", environment: .production)

        let request = try #require(server.requests.first)
        #expect(request.method == "POST")
        #expect(request.path == "/rest/v1/rpc/register_apns_device")
        #expect(request.body.contains(#""p_token":"0aff""#))
        #expect(request.body.contains(#""p_environment":"production""#))
    }

    @Test func unregisteringDeletesOnlyThisPhone() async throws {
        let server = StubServer { _ in .empty(status: 204) }
        let backend = SupabasePushDeviceBackend(client: server.makeClient())

        try await backend.unregister(token: "0aff")

        let request = try #require(server.requests.first)
        #expect(request.method == "DELETE")
        #expect(request.path == "/rest/v1/apns_devices")
        #expect(request.query.contains("token=eq.0aff"))
    }

    @Test func aServerErrorSurfaces() async {
        let server = StubServer { _ in .json(#"{"message":"nope"}"#, status: 500) }
        let backend = SupabasePushDeviceBackend(client: server.makeClient())

        await #expect(throws: (any Error).self) { try await backend.register(token: "0aff", environment: .sandbox) }
        await #expect(throws: (any Error).self) { try await backend.unregister(token: "0aff") }
    }

    @Test func theOfflineServicesAnswerWithoutTheNetwork() async throws {
        let quiet = OfflineNotificationPermission()
        #expect(await quiet.requestQuietDelivery() == .provisional)
        #expect(await quiet.requestQuietDelivery() == .provisional)
        let permission = OfflineNotificationPermission()
        #expect(await permission.status() == .notDetermined)
        #expect(await permission.requestAlerts() == .authorized)
        #expect(await permission.status() == .authorized)
        let denied = OfflineNotificationPermission(answer: .denied)
        #expect(await denied.requestAlerts() == .denied)

        let devices = OfflinePushDeviceBackend()
        try await devices.register(token: "0aff", environment: .sandbox)
        try await devices.unregister(token: "0aff")
    }

    @MainActor
    @Test func theSilentRegistrarDoesNothing() {
        SilentRemoteRegistrar().register()
    }
}
