import Foundation

/// Fetches URLs through one `URLSession`, reusing unexpired answers from the disk cache.
public nonisolated final class CachedHTTPClient: Sendable {
    private let session: URLSession
    private let cache: ExpiringDiskCache

    /// A session that keeps responses out of the shared URL cache, which would store request URLs containing API keys.
    public static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    var usesURLCache: Bool { session.configuration.urlCache != nil }

    public init(session: URLSession = CachedHTTPClient.makeSession(), cache: ExpiringDiskCache) {
        self.session = session
        self.cache = cache
    }

    @concurrent
    public func data(for request: APIRequest) async throws -> Data {
        let answer = try await fetch(request)
        if answer.isFresh { await remember(answer.data, for: request) }
        return answer.data
    }

    /// Fetches a request and decodes its JSON body, keeping it for next time only once it decodes.
    @concurrent
    public func decoded<Value: Decodable & Sendable>(_ type: Value.Type, for request: APIRequest) async throws -> Value {
        let answer = try await fetch(request)
        let value: Value
        do {
            value = try JSONDecoder().decode(type, from: answer.data)
        } catch {
            throw DataError.unreadableResponse
        }
        if answer.isFresh { await remember(answer.data, for: request) }
        return value
    }

    /// The cached answer while it lasts, else the network's; when the network or server is down, an expired answer beats none.
    @concurrent
    private func fetch(_ request: APIRequest) async throws -> Answer {
        let cacheable = request.timeToLive != nil
        if cacheable, let cached = await cache.value(forKey: request.cacheKey) { return Answer(data: cached, isFresh: false) }
        do {
            let (data, response) = try await session.data(from: request.url)
            guard let http = response as? HTTPURLResponse else { throw DataError.invalidResponse }
            guard NetworkConstants.successStatuses.contains(http.statusCode) else {
                let status = http.statusCode
                throw status == NetworkConstants.notFoundStatus ? DataError.notFound : DataError.requestFailed(status: status)
            }
            return Answer(data: data, isFresh: true)
        } catch where cacheable && Self.isOutage(error) {
            guard let stale = await cache.staleValue(forKey: request.cacheKey) else { throw error }
            return Answer(data: stale, isFresh: false)
        }
    }

    private func remember(_ data: Data, for request: APIRequest) async {
        guard let timeToLive = request.timeToLive else { return }
        await cache.store(data, forKey: request.cacheKey, timeToLive: timeToLive)
    }

    /// A dropped connection or a server error, which an older answer can cover; a missing page or cancelled read can't.
    private static func isOutage(_ error: any Error) -> Bool {
        if DataError.isCancellation(error) { return false }
        if error is URLError { return true }
        if case DataError.requestFailed(let status) = error { return status >= NetworkConstants.serverErrorStatus }
        return false
    }
}

/// Bytes read for a request, and whether they just came from the network.
private nonisolated struct Answer: Sendable {
    let data: Data
    let isFresh: Bool
}
