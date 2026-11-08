import Foundation
import TVBoxData

/// What Home reads from besides the member's own library: the catalog, corrected air dates, and where shows stream.
public nonisolated struct HomeServices: Sendable {
    let catalog: ShowCatalog
    let tvmaze: any TvmazeService
    let streaming: StreamingResolver
    let region: String
    let now: @Sendable () -> Date
    let calendar: Calendar

    public init(
        catalog: ShowCatalog,
        tvmaze: any TvmazeService,
        streaming: StreamingResolver,
        region: String,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .current
    ) {
        self.catalog = catalog
        self.tvmaze = tvmaze
        self.streaming = streaming
        self.region = region
        self.now = now
        self.calendar = calendar
    }
}
