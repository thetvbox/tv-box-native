import AppIntents
import Foundation

/// Marks the waiting episode of a show watched, from Siri, Shortcuts, a widget, or the Action button; it runs in the app.
public struct LogNextEpisodeIntent: AppIntent {
    public static let title: LocalizedStringResource = "Log Next Episode"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Marks the next episode of a show you're watching as watched.")
    @available(iOS 27, macOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Show")
    public var show: ShowEntity

    public init() {}

    public init(show: ShowEntity) {
        self.show = show
    }

    public static var parameterSummary: some ParameterSummary {
        Summary("Log the next episode of \(\.$show)")
    }

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let marked = try await WatchNextRegistry.service().markNextWatched(show)
        return .result(dialog: marked.dialog)
    }
}
