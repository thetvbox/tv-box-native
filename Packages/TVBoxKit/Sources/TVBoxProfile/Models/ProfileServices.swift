import Foundation
import TVBoxData

/// What Profile reads from besides the member's library: their diary rows, the catalog, and where shows stream.
public nonisolated struct ProfileServices: Sendable {
    let watched: any WatchedBackend
    let catalog: ShowCatalog
    let streaming: StreamingResolver
    let region: String
    let now: @Sendable () -> Date
    /// Nil where the device has no Apple Intelligence.
    let matcher: (any ActivityMatcher)?

    public init(
        watched: any WatchedBackend,
        catalog: ShowCatalog,
        streaming: StreamingResolver,
        region: String,
        now: @escaping @Sendable () -> Date = { .now },
        matcher: (any ActivityMatcher)? = nil
    ) {
        self.watched = watched
        self.catalog = catalog
        self.streaming = streaming
        self.region = region
        self.now = now
        self.matcher = matcher
    }
}
