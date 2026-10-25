import Foundation

/// One GET request, its cache key, and how long its answer may be reused.
public nonisolated struct APIRequest: Equatable, Sendable {
    public let url: URL
    public let cacheKey: String
    public let timeToLive: TimeInterval?

    public init(url: URL, cacheKey: String, timeToLive: TimeInterval?) {
        self.url = url
        self.cacheKey = cacheKey
        self.timeToLive = timeToLive
    }
}
