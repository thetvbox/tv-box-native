import Foundation

/// One GET request, its cache key, and how long its answer may be reused.
public nonisolated struct APIRequest: Equatable, Sendable {
    public let url: URL
    public let cacheKey: String
    public let timeToLive: TimeInterval?
    /// What a service wants to know about who asks, such as its key.
    public let headers: [String: String]

    public init(url: URL, cacheKey: String, timeToLive: TimeInterval?, headers: [String: String] = [:]) {
        self.url = url
        self.cacheKey = cacheKey
        self.timeToLive = timeToLive
        self.headers = headers
    }
}
