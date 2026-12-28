import Foundation

/// Fetches URLs through one `URLSession`, reusing unexpired answers from the disk cache.
public nonisolated final class CachedHTTPClient: Sendable {
    private let session: URLSession
    private let cache: ExpiringDiskCache
    /// Answers on their way, so screens asking for the same thing at once share one request.
    private let loads = SharedLoads<String, Data>()
    private let addresses: AddressPicker

    /// A session that keeps responses out of the shared URL cache, which would store request URLs containing API keys.
    public static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = nil
        return URLSession(configuration: configuration)
    }

    /// The app's own, which keeps which of TMDB's addresses works here from one launch to the next.
    public static func live(
        session: URLSession = CachedHTTPClient.makeSession(), cache: ExpiringDiskCache, preferencesSuite: String? = nil
    ) -> CachedHTTPClient {
        let usesBackup = UserDefaults(suiteName: preferencesSuite)?.bool(forKey: TmdbAPI.usesBackupKey) ?? false
        let addresses = AddressPicker(usesBackup: usesBackup) {
            UserDefaults(suiteName: preferencesSuite)?.set($0, forKey: TmdbAPI.usesBackupKey)
        }
        return CachedHTTPClient(session: session, cache: cache, addresses: addresses)
    }

    public convenience init(session: URLSession = CachedHTTPClient.makeSession(), cache: ExpiringDiskCache) {
        self.init(session: session, cache: cache, addresses: AddressPicker())
    }

    init(session: URLSession = CachedHTTPClient.makeSession(), cache: ExpiringDiskCache, addresses: AddressPicker) {
        self.session = session
        self.cache = cache
        self.addresses = addresses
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
        if answer.isFresh { remember(answer.data, for: request) }
        return value
    }

    /// The cached answer while it lasts, else the network's; when the network or server is down, an expired answer beats none.
    @concurrent
    private func fetch(_ request: APIRequest) async throws -> Answer {
        let cacheable = request.timeToLive != nil
        if cacheable, let cached = cache.value(forKey: request.cacheKey) { return Answer(data: cached, isFresh: false) }
        do {
            guard cacheable else { return Answer(data: try await download(request), isFresh: true) }
            let data = try await loads.value(for: request.cacheKey) { try await self.download(request) }
            return Answer(data: data, isFresh: true)
        } catch where cacheable && Self.isOutage(error) {
            guard let stale = cache.staleValue(forKey: request.cacheKey) else { throw error }
            return Answer(data: stale, isFresh: false)
        }
    }

    private func download(_ request: APIRequest) async throws -> Data {
        let session = session
        let read: @Sendable (URL) async throws -> Data = { url in
            var asked = URLRequest(url: url, timeoutInterval: NetworkConstants.patience)
            for (name, value) in request.headers { asked.setValue(value, forHTTPHeaderField: name) }
            return try await session.successfulData(for: asked)
        }
        guard let backup = request.backupURL else { return try await read(request.url) }
        return try await addresses.data(from: request.url, or: backup, download: read)
    }

    private func remember(_ data: Data, for request: APIRequest) {
        guard let timeToLive = request.timeToLive else { return }
        cache.store(data, forKey: request.cacheKey, timeToLive: timeToLive)
    }

    /// A dropped connection, a server error, or too many requests, which an older answer can cover; a missing page can't.
    private static func isOutage(_ error: any Error) -> Bool {
        if DataError.isCancellation(error) { return false }
        if error is URLError { return true }
        guard case DataError.requestFailed(let status) = error else { return false }
        return status >= NetworkConstants.serverErrorStatus || status == NetworkConstants.tooManyRequestsStatus
    }
}

/// Bytes read for a request, and whether they just came from the network.
private nonisolated struct Answer: Sendable {
    let data: Data
    let isFresh: Bool
}
