import Foundation
import Supabase
import TVBoxCore

public final class StubServer: Sendable {
    public let url: URL
    public let session: URLSession
    private let log = RequestLog()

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

    public func makeClient() -> SupabaseClient {
        SupabaseClientFactory(url: url, key: StubConstants.apiKey, session: session).makeEphemeralClient()
    }

    /// A backend talking to a stubbed Supabase, and the server that recorded what it asked.
    public static func backend<Backend>(
        _ make: (SupabaseClient) -> Backend,
        answering handler: @escaping @Sendable (RecordedRequest) throws -> StubResponse
    ) -> (Backend, StubServer) {
        let server = StubServer(handler: handler)
        return (make(server.makeClient()), server)
    }

    /// What Supabase answers when something breaks there.
    public static let failure: @Sendable (RecordedRequest) throws -> StubResponse = { _ in
        .json(#"{"message":"nope"}"#, status: StubConstants.serverError)
    }
}
