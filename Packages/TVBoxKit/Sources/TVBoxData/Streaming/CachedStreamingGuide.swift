import Foundation

/// Keeps the streaming guide's answers in memory for a few hours, so opening Search or a show again is instant and costs no call.
public actor CachedStreamingGuide: StreamingGuideBackend {
    private struct Entry<Value: Sendable>: Sendable {
        let value: Value
        let at: Date
    }

    private let backend: any StreamingGuideBackend
    private let lifetime: Duration
    private let now: @Sendable () -> Date
    private var charts: [String: Entry<[ServiceChart]>] = [:]
    private var links: [String: Entry<[WatchLink]>] = [:]

    public init(
        backend: any StreamingGuideBackend,
        lifetime: Duration = .seconds(DataLimits.streamingGuideSeconds),
        now: @escaping @Sendable () -> Date = { .now }
    ) {
        self.backend = backend
        self.lifetime = lifetime
        self.now = now
    }

    public func charts(region: String) async throws -> [ServiceChart] {
        if let kept = fresh(charts[region]) { return kept }
        let answer = try await backend.charts(region: region)
        if !answer.isEmpty { charts[region] = Entry(value: answer, at: now()) }
        return answer
    }

    public func links(showID: Int, region: String) async throws -> [WatchLink] {
        let key = "\(region)/\(showID)"
        if let kept = fresh(links[key]) { return kept }
        let answer = try await backend.links(showID: showID, region: region)
        links[key] = Entry(value: answer, at: now())
        return answer
    }

    /// The kept value while it's younger than the lifetime.
    private func fresh<Value>(_ entry: Entry<Value>?) -> Value? {
        guard let entry, now().timeIntervalSince(entry.at) < TimeInterval(lifetime.components.seconds) else { return nil }
        return entry.value
    }
}
