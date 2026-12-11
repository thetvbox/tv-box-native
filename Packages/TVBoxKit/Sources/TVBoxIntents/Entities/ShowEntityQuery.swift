import AppIntents
import Foundation

/// Finds the member's tracked shows for Siri and Shortcuts: what's up next first, or any tracked show by name.
public struct ShowEntityQuery: EntityStringQuery {
    public init() {}

    @available(iOS 27, macOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    public func entities(for identifiers: [Int]) async throws -> [ShowEntity] {
        try await WatchNextRegistry.service().trackedShows().filter { identifiers.contains($0.id) }
    }

    public func entities(matching string: String) async throws -> [ShowEntity] {
        try await WatchNextRegistry.service().trackedShows().filter { $0.name.localizedStandardContains(string) }
    }

    public func suggestedEntities() async throws -> [ShowEntity] {
        try await WatchNextRegistry.service().upNext().map(\.show)
    }
}
