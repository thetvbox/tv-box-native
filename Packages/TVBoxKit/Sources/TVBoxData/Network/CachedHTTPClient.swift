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
        if request.timeToLive != nil, let cached = await cache.value(forKey: request.cacheKey) { return cached }

        let (data, response) = try await session.data(from: request.url)
        guard let http = response as? HTTPURLResponse else { throw DataError.invalidResponse }
        guard NetworkConstants.successStatuses.contains(http.statusCode) else {
            throw http.statusCode == NetworkConstants.notFoundStatus ? DataError.notFound : DataError.requestFailed(status: http.statusCode)
        }

        if let timeToLive = request.timeToLive { await cache.store(data, forKey: request.cacheKey, timeToLive: timeToLive) }
        return data
    }

    /// Fetches a request and decodes its JSON body.
    @concurrent
    public func decoded<Value: Decodable & Sendable>(_ type: Value.Type, for request: APIRequest) async throws -> Value {
        let data = try await data(for: request)
        do {
            return try JSONDecoder().decode(type, from: data)
        } catch {
            throw DataError.unreadableResponse
        }
    }
}
