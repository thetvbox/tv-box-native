import Foundation
import Synchronization
import TVBoxData
import TVBoxTestSupport

/// A clock tests can move forward.
final class TestClock: Sendable {
    private let current = Mutex(Date(timeIntervalSince1970: 1_000_000))

    var now: Date { current.withLock { $0 } }

    func advance(by seconds: TimeInterval) {
        current.withLock { $0.addTimeInterval(seconds) }
    }
}

/// A cache in its own temporary directory.
struct TestCache {
    let directory: URL
    let clock = TestClock()
    let cache: ExpiringDiskCache

    init() {
        let directory = FileManager.default.temporaryDirectory.appending(path: "tvbox-cache-\(UUID().uuidString)")
        let clock = clock
        self.directory = directory
        cache = ExpiringDiskCache(directory: directory, now: { clock.now })
    }

    func client(session: URLSession) -> CachedHTTPClient {
        CachedHTTPClient(session: session, cache: cache)
    }
}

/// Counts the requests a handler answered and answers by path.
final class RoutedStub: Sendable {
    let server: StubServer

    init(routes: [String: StubResponse], fallback: StubResponse = .json("{}", status: 404)) {
        server = StubServer { request in routes[request.path] ?? fallback }
    }

    var requests: [RecordedRequest] { server.requests }
}
