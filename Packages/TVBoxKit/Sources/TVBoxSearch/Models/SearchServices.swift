import Foundation
import TVBoxData

/// What Search reads from: TMDB, where shows stream, and the member's region.
public nonisolated struct SearchServices: Sendable {
    let tmdb: any TmdbService
    let streaming: StreamingResolver
    let region: String

    public init(tmdb: any TmdbService, streaming: StreamingResolver, region: String) {
        self.tmdb = tmdb
        self.streaming = streaming
        self.region = region
    }
}
