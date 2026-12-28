import Foundation
import TVBoxData

/// Finds the activity that belongs to a show's world, such as therapy sessions for Shrinking; the app asks Apple Intelligence.
public protocol ActivityMatcher: Sendable {
    /// The name of an activity Watch Time knows, or nil when nothing could be found.
    func activity(suiting show: String, overview: String) async -> String?
}

/// What Watch Time compares the member's hours with because of the shows they watch.
extension ProfileModel {
    /// The activities that suit the shows watched longest.
    public var activityPicks: [String] {
        longestWatched.compactMap { activityMatches[$0] }
    }

    private var longestWatched: [Int] {
        library.watched.summaries
            .sorted { ($0.runtimeMinutesSum, $1.showID) > ($1.runtimeMinutesSum, $0.showID) }
            .prefix(ProfileConstants.matchedShows)
            .map(\.showID)
    }

    /// Asks about each of those shows once, and keeps the answers for the next launch.
    public func matchActivities() async {
        guard let matcher = services.matcher else { return }
        let ids = longestWatched.filter { activityMatches[$0] == nil && !askedActivities.contains($0) }
        guard !ids.isEmpty else { return }
        let shows = await services.catalog.readDetails(ids: ids).details
        for id in ids {
            guard let show = shows[id], let overview = show.overview, !overview.isEmpty else { continue }
            let name = await matcher.activity(suiting: show.name, overview: overview)
            guard !Task.isCancelled else { return }
            askedActivities.insert(id)
            activityMatches[id] = name
        }
    }
}
