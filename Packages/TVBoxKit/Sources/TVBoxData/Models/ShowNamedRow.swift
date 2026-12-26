/// A row that names the show it belongs to.
public nonisolated protocol ShowNamedRow {
    var showID: Int { get }
    var showName: String { get }
    var showPosterPath: String? { get }
}

public nonisolated extension ShowNamedRow {
    var show: ShowRef {
        ShowRef(id: showID, name: showName, posterPath: showPosterPath)
    }
}

nonisolated extension DiaryEntry: ShowNamedRow {}
nonisolated extension EpisodeWatched: ShowNamedRow {}
nonisolated extension ShowActivity: ShowNamedRow {}
nonisolated extension ShowDropped: ShowNamedRow {}
nonisolated extension GroupActivityEvent: ShowNamedRow {}
nonisolated extension ShowListItem: ShowNamedRow {}
nonisolated extension ShowRating: ShowNamedRow {}
nonisolated extension ShowRewatch: ShowNamedRow {}
nonisolated extension ShowWatchSummary: ShowNamedRow {}
nonisolated extension WatchlistItem: ShowNamedRow {}
nonisolated extension UndatedShowWatchSummary: ShowNamedRow {}
