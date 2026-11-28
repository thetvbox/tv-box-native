import Foundation
import TVBoxData

/// What Search reads from: TMDB, where shows stream, each service's charts, and the member's region.
public nonisolated struct SearchServices: Sendable {
    let tmdb: any TmdbService
    let streaming: StreamingResolver
    let guide: any StreamingGuideBackend
    let region: String

    public init(tmdb: any TmdbService, streaming: StreamingResolver, guide: any StreamingGuideBackend, region: String) {
        self.tmdb = tmdb
        self.streaming = streaming
        self.guide = guide
        self.region = region
    }
}
