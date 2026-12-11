import AppIntents
import Foundation

/// Marks the episode at the top of Up Next watched, with nothing to pick; the Control Center control and Action button use it.
public struct LogUpNextIntent: AppIntent {
    public static let title: LocalizedStringResource = "Log Up Next"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Marks the episode waiting at the top of Up Next as watched.")
    @available(iOS 27, macOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    public init() {}

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let service = try WatchNextRegistry.service()
        guard let top = try await service.upNext().first else {
            return .result(dialog: WhatsNextIntent.intentDialog(for: []))
        }
        let marked = try await service.markNextWatched(top.show)
        return .result(dialog: marked.dialog)
    }
}
