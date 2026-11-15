import AppIntents
import CoreSpotlight
import Foundation

/// Keeps Spotlight's list of the member's shows in step with their library, so typing a show's name finds it.
public struct ShowIndex: Sendable {
    public init() {}

    /// Replaces what Spotlight holds with these shows; the latest call wins.
    public func replace(with shows: [ShowEntity]) async {
        let index = CSSearchableIndex.default()
        try? await index.deleteAppEntities(ofType: ShowEntity.self)
        try? await index.indexAppEntities(shows)
    }

    /// Clears Spotlight on sign-out, so nobody else finds the member's shows.
    public func clear() async {
        try? await CSSearchableIndex.default().deleteAppEntities(ofType: ShowEntity.self)
    }
}
