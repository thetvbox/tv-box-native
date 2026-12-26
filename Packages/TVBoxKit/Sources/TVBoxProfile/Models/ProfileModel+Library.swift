import Foundation
import TVBoxCore
import TVBoxData

extension ProfileModel {
    /// The finished shows after the filter, in the order picked.
    public func history(filteredBy filter: HistoryFilter, order: HistoryOrder) -> [ShowActivity] {
        let shows = HistoryFiltering.apply(filter, to: history, details: details, platformNames: platformNames)
        switch order {
        case .recent, .service: return ShowActivityFilters.sortHistory(shows, by: .recent)
        case .rating: return ShowActivityFilters.sortHistory(shows, by: .rating)
        case .finished: return ShowActivityFilters.sortHistory(shows, by: .finished)
        case .name: return ShowActivityFilters.sortHistory(shows, by: .name)
        }
    }

    /// The filtered finished shows grouped by where they stream, services by name and shows not streaming last.
    public func historyByService(filteredBy filter: HistoryFilter) -> [ServiceGroup] {
        let shows = history(filteredBy: filter, order: .recent)
        let grouped = Dictionary(grouping: shows) { providers[$0.showID].map { ServiceName.short($0.name) } ?? "" }
        return grouped.keys
            .sorted { lhs, rhs in lhs.isEmpty != rhs.isEmpty ? !lhs.isEmpty : lhs.localizedStandardCompare(rhs) == .orderedAscending }
            .map { ServiceGroup(service: $0.isEmpty ? nil : $0, shows: grouped[$0] ?? []) }
    }

    /// Every choice the history filters can offer for the finished shows.
    public var historyFacets: HistoryFacets {
        HistoryFiltering.facets(history, details: details, platformNames: platformNames)
    }

    /// Takes a show off the watchlist, with an undo.
    public func removeFromWatchlist(_ show: ShowRef) async {
        if !(await library.removeFromWatchlist(show)) { report(library.watchlist.errorMessage) }
    }

    /// Whether a saved show has yet to be started.
    public func canStart(_ show: ShowRef) -> Bool {
        library.canStart(showID: show.id)
    }

    /// Moves a saved show to Continue Watching, with an undo.
    public func startWatching(_ show: ShowRef) async {
        if !(await library.startWatching(show)) { report(library.started.errorMessage) }
    }

    /// Picks a dropped show back up, with an undo.
    public func resume(showID: Int, name: String) async {
        let message = String(localized: "Picked \(name) back up", bundle: .module)
        if !(await library.dropped.remove(showID: showID, undoMessage: message)) { report(library.dropped.errorMessage) }
    }

    /// Rates a finished show from the profile, with an undo, since it leaves the list of shows to rate at once.
    public func rate(_ show: ShowActivity, rating: Double) async {
        let row = ShowRating.draft(userID: library.userID, show: show.show, rating: rating, at: .now)
        let message = String(localized: "Rated \(show.showName)", bundle: .module)
        if !(await library.ratings.save(row, undoMessage: message)) { report(library.ratings.errorMessage) }
    }

    /// Starts a new, empty list.
    @discardableResult
    public func createList(named name: String) async -> Bool {
        guard !name.trimmed.isEmpty else { return false }
        guard await library.lists.create(name: name) != nil else {
            report(library.lists.errorMessage)
            return false
        }
        return true
    }

    func report(_ message: String?) {
        saveError = message ?? DataError.unsavedChange
    }
}
