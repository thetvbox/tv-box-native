import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct CachedHTTPClientTests {
    private struct Greeting: Decodable, Sendable, Equatable {
        let hello: String
    }

    private func request(_ server: StubServer, path: String = "/greeting", ttl: TimeInterval? = 60) -> APIRequest {
        APIRequest(url: server.url.appending(path: path), cacheKey: path, timeToLive: ttl)
    }

    @Test func aSuccessfulAnswerIsReturned() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)

        let data = try await client.data(for: request(server))

        #expect(String(bytes: data, encoding: .utf8) == #"{"hello":"world"}"#)
    }

    @Test func aCacheableAnswerIsReusedWithoutAskingAgain() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)

        _ = try await client.data(for: request(server))
        _ = try await client.data(for: request(server))

        #expect(server.requests.count == 1)
    }

    @Test func screensAskingAtOnceShareOneRequest() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)
        let request = request(server)

        async let first = client.data(for: request)
        async let second = client.decoded(Greeting.self, for: request)
        let (data, greeting) = try await (first, second)

        #expect(!data.isEmpty)
        #expect(greeting == Greeting(hello: "world"))
        #expect(server.requests.count == 1)
    }

    @Test func anExpiredAnswerIsFetchedAgain() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let test = TestCache()
        let client = test.client(session: server.session)

        _ = try await client.data(for: request(server, ttl: 10))
        test.clock.advance(by: 11)
        _ = try await client.data(for: request(server, ttl: 10))

        #expect(server.requests.count == 2)
    }

    @Test func aRequestWithoutALifetimeIsNeverCached() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)

        _ = try await client.data(for: request(server, ttl: nil))
        _ = try await client.data(for: request(server, ttl: nil))

        #expect(server.requests.count == 2)
    }

    @Test func aMissingResourceIsNotFound() async {
        let server = StubServer { _ in .json("{}", status: 404) }
        let client = TestCache().client(session: server.session)

        await #expect(throws: DataError.notFound) { try await client.data(for: request(server)) }
    }

    @Test func aServerErrorIsAFailedRequestWithItsStatus() async {
        let server = StubServer { _ in .json("{}", status: 503) }
        let client = TestCache().client(session: server.session)

        await #expect(throws: DataError.requestFailed(status: 503)) { try await client.data(for: request(server)) }
    }

    @Test func aFailedAnswerIsNotCached() async throws {
        let server = StubServer { _ in .json("{}", status: 500) }
        let client = TestCache().client(session: server.session)

        _ = try? await client.data(for: request(server))
        _ = try? await client.data(for: request(server))

        #expect(server.requests.count == 2)
    }

    @Test func aResponseThatIsNotHTTPIsInvalid() async throws {
        let file = FileManager.default.temporaryDirectory.appending(path: "tvbox-\(UUID().uuidString).json")
        try Data("{}".utf8).write(to: file)
        let client = TestCache().client(session: .shared)

        await #expect(throws: DataError.invalidResponse) {
            try await client.data(for: APIRequest(url: file, cacheKey: "file", timeToLive: nil))
        }
    }

    @Test func aTransportFailureSurfaces() async {
        let server = StubServer { _ in throw URLError(.notConnectedToInternet) }
        let client = TestCache().client(session: server.session)

        await #expect(throws: URLError.self) { try await client.data(for: request(server)) }
    }

    @Test func anExpiredAnswerCoversForANetworkOrServerOutage() async throws {
        let failure = Failure()
        let server = StubServer { _ in
            if failure.status == 0 { throw URLError(.notConnectedToInternet) }
            return .json(#"{"hello":"world"}"#, status: failure.status)
        }
        let test = TestCache()
        let client = test.client(session: server.session)
        _ = try await client.data(for: request(server, ttl: 10))
        test.clock.advance(by: 11)

        failure.status = 0
        #expect(try await client.decoded(Greeting.self, for: request(server, ttl: 10)) == Greeting(hello: "world"))
        failure.status = 503
        #expect(try await client.decoded(Greeting.self, for: request(server, ttl: 10)) == Greeting(hello: "world"))
        failure.status = 404
        await #expect(throws: DataError.notFound) { try await client.data(for: request(server, ttl: 10)) }
    }

    @Test func aBodyThatDoesNotDecodeIsNotKept() async throws {
        let body = Failure()
        body.status = 0
        let server = StubServer { _ in .json(body.status == 0 ? #"{"nope":1}"# : #"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)

        await #expect(throws: DataError.unreadableResponse) { try await client.decoded(Greeting.self, for: request(server)) }
        body.status = 1
        #expect(try await client.decoded(Greeting.self, for: request(server)) == Greeting(hello: "world"))
        #expect(server.requests.count == 2)
    }

    @Test func decodingReadsTheJSONBody() async throws {
        let server = StubServer { _ in .json(#"{"hello":"world"}"#) }
        let client = TestCache().client(session: server.session)

        let value = try await client.decoded(Greeting.self, for: request(server))

        #expect(value == Greeting(hello: "world"))
    }

    @Test func aBodyThatDoesNotDecodeIsUnreadable() async {
        let server = StubServer { _ in .json(#"{"nope":1}"#) }
        let client = TestCache().client(session: server.session)

        await #expect(throws: DataError.unreadableResponse) { try await client.decoded(Greeting.self, for: request(server)) }
    }

    @Test func theDefaultSessionKeepsResponsesOutOfTheSharedURLCache() {
        #expect(!CachedHTTPClient(cache: TestCache().cache).usesURLCache)
    }

    @Test func aSessionPassedInIsUsedAsGiven() {
        let server = StubServer { _ in .json("{}") }
        #expect(TestCache().client(session: server.session).usesURLCache == (server.session.configuration.urlCache != nil))
    }
}

/// A status the stub server answers with, changed partway through a test; zero drops the connection.
private final class Failure: @unchecked Sendable {
    var status = 200
}
