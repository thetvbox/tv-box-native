import Foundation
import Synchronization
import TVBoxData
import TVBoxTestSupport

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

final class RoutedStub: Sendable {
    let server: StubServer

    init(routes: [String: StubResponse], fallback: StubResponse = .json("{}", status: 404)) {
        server = StubServer { request in routes[request.path] ?? fallback }
    }

    var requests: [RecordedRequest] { server.requests }
}
