import AppIntents
import CoreSpotlight
import Foundation
import os

/// Keeps Spotlight's list of the member's shows in step with their library, so typing a show's name finds it.
public struct ShowIndex: Sendable {
    public init() {}

    /// Replaces what Spotlight holds with these shows; the latest call wins.
    public func replace(with shows: [ShowEntity]) async {
        let index = CSSearchableIndex.default()
        do {
            try await index.deleteAppEntities(ofType: ShowEntity.self)
            try await index.indexAppEntities(shows)
        } catch {
            Self.logger.error("Spotlight wasn't updated: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Clears Spotlight on sign-out, so nobody else finds the member's shows.
    public func clear() async {
        do {
            try await CSSearchableIndex.default().deleteAppEntities(ofType: ShowEntity.self)
        } catch {
            Self.logger.error("Spotlight wasn't cleared: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static let logger = Logger(subsystem: IntentsConstants.logSubsystem, category: IntentsConstants.logCategory)
}
