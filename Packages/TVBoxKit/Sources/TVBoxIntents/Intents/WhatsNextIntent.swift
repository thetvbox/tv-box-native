import AppIntents
import Foundation
import SwiftUI

/// Says which episodes are out and waiting, and shows them with how far through each show the member is.
public struct WhatsNextIntent: AppIntent {
    public static let title: LocalizedStringResource = "What's Next"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Lists the episodes out and waiting for you, most recently watched show first.")
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    public init() {}

    public func perform() async throws -> some IntentResult & ReturnsValue<[ShowEntity]> & ProvidesDialog & ShowsSnippetView {
        let waiting = try await WatchNextRegistry.service().upNext()
        let shown = Array(waiting.prefix(IntentsConstants.spokenLimit))
        let shows = waiting.map(\.show)
        return .result(value: shows, dialog: IntentDialog(Self.dialog(for: shown)), view: UpNextSnippet(episodes: shown))
    }

    /// "Up next: Severance S2 E5, The Bear S3 E2.", or that nothing is waiting.
    static func dialog(for episodes: [WaitingEpisode]) -> LocalizedStringResource {
        guard !episodes.isEmpty else {
            return LocalizedStringResource("Nothing's waiting. You're all caught up.", bundle: IntentsText.bundle)
        }
        let list = episodes.map { "\($0.showName) \($0.code)" }.formatted(.list(type: .and))
        return LocalizedStringResource("Up next: \(list).", bundle: IntentsText.bundle)
    }
}
