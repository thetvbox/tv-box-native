import Foundation
import Synchronization
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct AddressPickerTests {
    private static let usual = TmdbAPI.baseURL
    private static let backup = TmdbAPI.backupURL
    private static let answer = Data("shows".utf8)

    /// Records who was asked, in order, and answers as each address is told to.
    private final class Downloads: Sendable {
        private let log = Mutex<[URL]>([])
        private let answers: @Sendable (URL) async throws -> Data

        init(_ answers: @escaping @Sendable (URL) async throws -> Data) {
            self.answers = answers
        }

        var asked: [URL] { log.withLock { $0 } }

        func callAsFunction(_ url: URL) async throws -> Data {
            log.withLock { $0.append(url) }
            return try await answers(url)
        }
    }

    private func read(_ picker: AddressPicker, _ downloads: Downloads) async throws -> Data {
        try await picker.data(from: Self.usual, or: Self.backup) { try await downloads($0) }
    }

    @Test func theUsualAddressAloneIsAskedWhileItAnswers() async throws {
        let downloads = Downloads { _ in Self.answer }

        #expect(try await read(AddressPicker(), downloads) == Self.answer)
        #expect(downloads.asked == [Self.usual])
    }

    @Test(arguments: [URLError.Code.cannotFindHost, .secureConnectionFailed, .serverCertificateUntrusted])
    func aBlockedAddressGivesWayAtOnceAndIsRemembered(code: URLError.Code) async throws {
        let kept = Mutex<[Bool]>([])
        let picker = AddressPicker { usesBackup in kept.withLock { $0.append(usesBackup) } }
        let downloads = Downloads { url in
            if url == Self.usual { throw URLError(code) }
            return Self.answer
        }

        _ = try await read(picker, downloads)
        _ = try await read(picker, downloads)

        #expect(downloads.asked == [Self.usual, Self.backup, Self.backup])
        #expect(kept.withLock { $0 } == [true])
    }

    @Test func aQuietAddressIsNotWaitedForToTimeOut() async throws {
        let downloads = Downloads { url in
            if url == Self.usual { try await Task.sleep(for: .seconds(60)) }
            return Self.answer
        }

        #expect(try await read(AddressPicker(headStart: .milliseconds(10)), downloads) == Self.answer)
        #expect(downloads.asked == [Self.usual, Self.backup])
    }

    @Test func theUsualAddressIsUsedAgainWhenTheOtherStopsAnswering() async throws {
        let kept = Mutex<[Bool]>([])
        let picker = AddressPicker(usesBackup: true) { usesBackup in kept.withLock { $0.append(usesBackup) } }
        let downloads = Downloads { url in
            if url == Self.backup { throw URLError(.cannotConnectToHost) }
            return Self.answer
        }

        _ = try await read(picker, downloads)

        #expect(downloads.asked == [Self.backup, Self.usual])
        #expect(kept.withLock { $0 } == [false])
    }

    @Test(arguments: [DataError.notFound, .requestFailed(status: 500)])
    func anAnswerOfTheServicesOwnIsFinal(error: DataError) async {
        let downloads = Downloads { _ in throw error }

        await #expect(throws: error) { _ = try await read(AddressPicker(), downloads) }
        #expect(downloads.asked == [Self.usual])
    }

    @Test func withNeitherReachableTheReasonIsThrown() async {
        let downloads = Downloads { _ in throw URLError(.cannotFindHost) }

        await #expect(throws: URLError(.cannotFindHost)) { _ = try await read(AddressPicker(), downloads) }
        #expect(downloads.asked == [Self.usual, Self.backup])
    }

    @Test func offlineNeitherIsTriedTwice() async {
        let downloads = Downloads { _ in throw URLError(.notConnectedToInternet) }

        await #expect(throws: URLError(.notConnectedToInternet)) { _ = try await read(AddressPicker(), downloads) }
        #expect(downloads.asked == [Self.usual])
    }

    @Test func tmdbIsReadFromItsOtherAddressWhenTheUsualOneIsBlocked() async throws {
        let blocked = StubServer { _ in throw URLError(.cannotFindHost) }
        let server = StubServer { _ in .json(#"{"results":[]}"#) }
        let client = TmdbClient(
            http: TestCache().client(session: server.session), apiKey: "secret",
            baseURL: blocked.url.appending(path: "3"), backupURL: server.url.appending(path: "3")
        )

        #expect(try await client.trendingShows().isEmpty)
        #expect(server.requests.map(\.path) == ["/3/trending/tv/week"])
    }

    @Test func theNextLaunchStartsWithTheAddressThatWorked() async throws {
        struct Empty: Decodable, Sendable {}
        let suite = TestDefaults()
        let blocked = StubServer { _ in throw URLError(.cannotFindHost) }
        let server = StubServer { _ in .json("{}") }
        for path in ["first", "second"] {
            let client = CachedHTTPClient.live(session: server.session, cache: TestCache().cache, preferencesSuite: suite.suite)
            let request = APIRequest(
                url: blocked.url.appending(path: path), cacheKey: path, timeToLive: nil, backupURL: server.url.appending(path: path)
            )
            _ = try await client.decoded(Empty.self, for: request)
        }

        #expect(blocked.requests.count == 1)
        #expect(server.requests.count == 2)
    }
}
