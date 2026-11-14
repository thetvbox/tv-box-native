import Foundation

/// Merges one user's rows into one `ShowActivity` per show, keeping the order shows were first seen.
nonisolated struct ShowActivityBuilder {
    private(set) var entries: [ShowActivity] = []
    private var positions: [Int: Int] = [:]

    private mutating func position(showID: Int, name: String, posterPath: String?) -> Int {
        if let existing = positions[showID] { return existing }
        entries.append(ShowActivity(showID: showID, showName: name, showPosterPath: posterPath))
        positions[showID] = entries.count - 1
        return entries.count - 1
    }

    mutating func add(_ rating: ShowRating) {
        let index = position(showID: rating.showID, name: rating.showName, posterPath: rating.showPosterPath)
        entries[index].rating = rating.rating
        entries[index].ratedAt = rating.ratedAt
    }

    mutating func add(_ started: ShowStarted) {
        let index = position(showID: started.showID, name: started.showName, posterPath: started.showPosterPath)
        entries[index].started = true
        entries[index].startedAt = started.startedAt
        entries[index].totalEpisodes = started.showTotalEpisodes
    }

    mutating func add(_ summary: ShowWatchSummary) {
        let index = position(showID: summary.showID, name: summary.showName, posterPath: summary.showPosterPath)
        entries[index].watchedCount = summary.watchedCount
        entries[index].totalEpisodes = [entries[index].totalEpisodes, summary.totalEpisodes].compactMap { $0 }.max()
        entries[index].lastWatchedAt = summary.lastWatchedAt
        entries[index].lastWatchedAtUnknown = summary.lastWatchedAtUnknown
        entries[index].refreshFinished()
    }

    mutating func markDismissed(_ dismissed: ShowDismissed) {
        guard let index = positions[dismissed.showID] else { return }
        entries[index].dismissed = true
    }

    mutating func markDropped(_ dropped: ShowDropped) {
        guard let index = positions[dropped.showID] else { return }
        entries[index].dropped = true
    }
}
