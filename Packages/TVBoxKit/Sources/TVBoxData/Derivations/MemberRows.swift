import Foundation

/// One member's tracking rows, collected from group-wide fetches.
nonisolated struct MemberRows {
    var username: String?
    var ratings: [ShowRating] = []
    var watched: [EpisodeWatched] = []
    var started: [ShowStarted] = []
    var dismissed: [ShowDismissed] = []
    var dropped: [ShowDropped] = []

    var activities: [ShowActivity] {
        ShowActivitySummary.summarize(ratings: ratings, watched: watched, started: started, dismissed: dismissed, dropped: dropped)
    }
}

/// Groups group-wide rows by member, keeping the order members were first seen.
nonisolated struct MemberRowsIndex {
    private(set) var order: [UUID] = []
    private(set) var members: [UUID: MemberRows] = [:]

    private mutating func update(_ userID: UUID, username: String?, _ change: (inout MemberRows) -> Void) {
        if members[userID] == nil { order.append(userID) }
        var member = members[userID] ?? MemberRows()
        member.username = username ?? member.username
        change(&member)
        members[userID] = member
    }

    mutating func add(_ rating: WithUser<ShowRating>) {
        update(rating.row.userID, username: rating.username) { $0.ratings.append(rating.row) }
    }

    mutating func add(_ watched: WithUser<EpisodeWatched>) {
        update(watched.row.userID, username: watched.username) { $0.watched.append(watched.row) }
    }

    mutating func add(_ started: WithUser<ShowStarted>) {
        update(started.row.userID, username: started.username) { $0.started.append(started.row) }
    }

    mutating func add(_ dismissed: WithUser<ShowDismissed>) {
        update(dismissed.row.userID, username: dismissed.username) { $0.dismissed.append(dismissed.row) }
    }

    mutating func add(_ dropped: WithUser<ShowDropped>) {
        update(dropped.row.userID, username: dropped.username) { $0.dropped.append(dropped.row) }
    }

    /// Members in first-seen order.
    var ordered: [(id: UUID, rows: MemberRows)] {
        order.compactMap { id in members[id].map { (id, $0) } }
    }
}
