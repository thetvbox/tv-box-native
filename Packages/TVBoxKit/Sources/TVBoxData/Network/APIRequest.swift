import Foundation

/// One GET request, its cache key, and how long its answer may be reused.
public nonisolated struct APIRequest: Equatable, Sendable {
    public let url: URL
    public let cacheKey: String
    public let timeToLive: TimeInterval?
    /// What a service wants to know about who asks, such as its key.
    public let headers: [String: String]
    /// Another address of the same service, for where the usual one can't be reached.
    public let backupURL: URL?

    public init(url: URL, cacheKey: String, timeToLive: TimeInterval?, headers: [String: String] = [:], backupURL: URL? = nil) {
        self.url = url
        self.backupURL = backupURL
        self.cacheKey = cacheKey
        self.timeToLive = timeToLive
        self.headers = headers
    }
}
