import CryptoKit
import Foundation
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxTestSupport

@MainActor
struct AppCheckTests {
    private let defaults = TestDefaults()
    private nonisolated static let path = "/functions/v1/app-attest"
    private nonisolated static let started = #"{"confirmed":false,"challenge":"abc"}"#
    private nonisolated static let confirmed = #"{"confirmed":true}"#

    private func check(
        _ attestor: FakeAttestor = FakeAttestor(),
        limit: Duration = .seconds(5),
        _ handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) async throws -> (SupabaseAppCheck, StubServer) {
        let (server, client) = try await StubServer.signedIn(handler: handler)
        return (SupabaseAppCheck(client: client, attestor: attestor, defaults: defaults.values, limit: limit), server)
    }

    @Test func answersTheServersChallengeWithApplesStatementOverItsHash() async throws {
        let (check, server) = try await check { request in
            .json(request.body.contains(#""action":"start""#) ? Self.started : Self.confirmed)
        }
        await check.confirm()

        let requests = server.requests(forPath: Self.path)
        let hash = Data(SHA256.hash(data: Data("abc".utf8)))
        let statement = Data("key-1".utf8) + hash
        let finish = try #require(requests.last?.body.replacingOccurrences(of: #"\/"#, with: "/"))
        #expect(requests.count == 2)
        #expect(finish.contains(#""action":"finish""#))
        #expect(finish.contains(#""key_id":"key-1""#))
        #expect(finish.contains(statement.base64EncodedString()))
    }

    @Test func aSignInAlreadyConfirmedIsNotAskedAgain() async throws {
        let (check, server) = try await check { _ in .json(Self.confirmed) }
        await check.confirm()
        await check.confirm()
        #expect(server.requests(forPath: Self.path).count == 1)
    }

    @Test func aFailedCheckIsTriedAgainNextTime() async throws {
        let (check, server) = try await check { _ in .json(#"{"error":"down"}"#, status: 500) }
        await check.confirm()
        await check.confirm()
        #expect(server.requests(forPath: Self.path).count == 2)
    }

    @Test func aSlowCheckIsLeftBehind() async throws {
        let (check, server) = try await check(FakeAttestor(delay: .seconds(60)), limit: .milliseconds(50)) { _ in .json(Self.started) }
        await check.confirm()
        #expect(server.requests(forPath: Self.path).count == 1, "nothing was sent back")
    }

    @Test func aDeviceWithoutAppAttestAsksNothing() async throws {
        let (check, server) = try await check(FakeAttestor(isSupported: false)) { _ in .json(Self.started) }
        await check.confirm()
        #expect(server.requests(forPath: Self.path).isEmpty)
    }

    @Test func applesOwnServiceIsMissingFromSimulators() async throws {
        let apple = AppleAppAttestor()
        #expect(!apple.isSupported)
        await #expect(throws: (any Error).self) { try await apple.generateKey() }
        await #expect(throws: (any Error).self) { try await apple.attest("key", over: Data(SHA256.hash(data: Data()))) }

        let (server, client) = try await StubServer.signedIn { _ in .json(Self.started) }
        await SupabaseAppCheck(client: client).confirm()
        await NoAppCheck().confirm()
        #expect(server.requests(forPath: Self.path).isEmpty)
    }
}

private struct FakeAttestor: AppAttestor {
    var isSupported = true
    var delay: Duration = .zero

    func generateKey() async throws -> String {
        try await Task.sleep(for: delay)
        return "key-1"
    }

    func attest(_ key: String, over hash: Data) async throws -> Data {
        Data(key.utf8) + hash
    }
}
