import Foundation
import TVBoxData

/// What Home reads from besides the member's own library: the catalog, corrected air dates, where shows stream, and scores to read ahead.
public nonisolated struct HomeServices: Sendable {
    let catalog: ShowCatalog
    let tvmaze: any TvmazeService
    let streaming: StreamingResolver
    let scores: ScoreBook
    let groupRatings: GroupRatingsBook
    let region: String
    let now: @Sendable () -> Date
    let calendar: Calendar

    public init(
        catalog: ShowCatalog,
        tvmaze: any TvmazeService,
        streaming: StreamingResolver,
        scores: ScoreBook,
        groupRatings: GroupRatingsBook,
        region: String,
        now: @escaping @Sendable () -> Date = { .now },
        calendar: Calendar = .autoupdatingCurrent
    ) {
        self.catalog = catalog
        self.tvmaze = tvmaze
        self.streaming = streaming
        self.scores = scores
        self.groupRatings = groupRatings
        self.region = region
        self.now = now
        self.calendar = calendar
    }
}
