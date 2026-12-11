import AppIntents
import Foundation
import SwiftUI

/// Says which episodes are out and waiting, and shows them with how far through each show the member is.
public struct WhatsNextIntent: AppIntent {
    public static let title: LocalizedStringResource = "What's Next"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Lists the episodes out and waiting for you, most recently watched show first.")
    @available(iOS 27, macOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    public init() {}

    public func perform() async throws -> some IntentResult & ReturnsValue<[ShowEntity]> & ProvidesDialog & ShowsSnippetView {
        let waiting = try await WatchNextRegistry.service().upNext()
        let shown = Array(waiting.prefix(IntentsConstants.spokenLimit))
        let shows = waiting.map(\.show)
        return .result(value: shows, dialog: Self.intentDialog(for: shown), view: UpNextSnippet(episodes: shown))
    }

    /// "Up next: Severance S2 E5, The Bear S3 E2.", or that nothing is waiting.
    static func dialog(for episodes: [WaitingEpisode]) -> LocalizedStringResource {
        guard !episodes.isEmpty else {
            return LocalizedStringResource("Nothing's waiting. You're all caught up.", bundle: IntentsText.bundle)
        }
        let list = episodes.map { "\($0.showName) \($0.code)" }.formatted(.list(type: .and))
        return LocalizedStringResource("Up next: \(list).", bundle: IntentsText.bundle)
    }

    /// The same in full words for Siri to say.
    static func spokenDialog(for episodes: [WaitingEpisode]) -> LocalizedStringResource {
        guard !episodes.isEmpty else { return dialog(for: episodes) }
        let list = episodes.map { String(localized: "\($0.showName), season \($0.season), episode \($0.number)", bundle: .module) }
        return LocalizedStringResource("Up next: \(list.formatted(.list(type: .and))).", bundle: IntentsText.bundle)
    }

    /// Siri says the full words and shows the short codes.
    static func intentDialog(for episodes: [WaitingEpisode]) -> IntentDialog {
        IntentDialog(full: spokenDialog(for: episodes), supporting: dialog(for: episodes))
    }
}
