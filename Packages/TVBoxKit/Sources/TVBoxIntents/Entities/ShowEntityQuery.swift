import AppIntents
import Foundation

/// Finds the member's tracked shows for Siri and Shortcuts: what's up next first, or any tracked show by name.
public struct ShowEntityQuery: EntityStringQuery {
    public init() {}

    @available(iOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    /// Tracked shows first; any other show, such as one on screen the member hasn't tracked, is read from TMDB.
    public func entities(for identifiers: [Int]) async throws -> [ShowEntity] {
        let service = try WatchNextRegistry.service()
        let tracked = try await service.trackedShows().filter { identifiers.contains($0.id) }
        var found = tracked
        for id in identifiers where !tracked.contains(where: { $0.id == id }) {
            if let show = try await service.show(id: id) { found.append(show) }
        }
        return found
    }

    public func entities(matching string: String) async throws -> [ShowEntity] {
        try await WatchNextRegistry.service().trackedShows().filter { $0.name.localizedStandardContains(string) }
    }

    public func suggestedEntities() async throws -> [ShowEntity] {
        try await WatchNextRegistry.service().upNext().map(\.show)
    }
}
