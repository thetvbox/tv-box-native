import Foundation
import Supabase
import TVBoxCore

/// A fake backend on its own host: it answers requests with the handler and records them.
public final class StubServer: Sendable {
    public let url: URL
    public let session: URLSession
    private let log = RequestLog()

    /// With `host` the server answers for that real hostname, so a client built with its default URL can be tested.
    public init(host: String? = nil, handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse) {
        let host = host ?? "\(UUID().uuidString.lowercased())\(StubConstants.hostSuffix)"
        guard let url = URL(string: "https://\(host)") else { preconditionFailure("Invalid stub URL for \(host)") }
        self.url = url

        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        session = URLSession(configuration: configuration)

        StubURLProtocol.register(host: host) { [log] request in
            log.append(request)
            return try handler(request)
        }
    }

    public var requests: [RecordedRequest] {
        log.all
    }

    public func requests(forPath path: String) -> [RecordedRequest] {
        requests.filter { $0.path == path }
    }

    /// A client with in-memory session storage that talks only to this server.
    public func makeClient() -> SupabaseClient {
        SupabaseClientFactory(url: url, key: StubConstants.apiKey, session: session).makeEphemeralClient()
    }
}
