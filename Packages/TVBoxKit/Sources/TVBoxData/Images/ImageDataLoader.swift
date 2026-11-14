import Foundation

/// Fetches an image's bytes; the app reads them over the network, tests from memory.
public nonisolated protocol ImageDataLoader: Sendable {
    func data(for url: URL) async throws -> Data
}

/// Reads images through a session whose URL cache keeps them on disk, so a poster seen once loads offline afterwards.
public nonisolated final class URLSessionImageLoader: ImageDataLoader {
    private let session: URLSession

    public init(session: URLSession = URLSessionImageLoader.makeSession()) {
        self.session = session
    }

    /// TMDB's image URLs carry no keys, so unlike the API they can live in a URL cache.
    public static func makeSession() -> URLSession {
        let configuration = URLSessionConfiguration.default
        configuration.urlCache = URLCache(
            memoryCapacity: 0,
            diskCapacity: ImageConstants.diskCapacity,
            directory: URL.cachesDirectory.appending(path: ImageConstants.diskDirectoryName)
        )
        configuration.requestCachePolicy = .returnCacheDataElseLoad
        return URLSession(configuration: configuration)
    }

    @concurrent
    public func data(for url: URL) async throws -> Data {
        let (data, response) = try await session.data(from: url)
        guard let http = response as? HTTPURLResponse else { throw DataError.invalidResponse }
        guard NetworkConstants.successStatuses.contains(http.statusCode) else {
            throw http.statusCode == NetworkConstants.notFoundStatus ? DataError.notFound : DataError.requestFailed(status: http.statusCode)
        }
        return data
    }
}
