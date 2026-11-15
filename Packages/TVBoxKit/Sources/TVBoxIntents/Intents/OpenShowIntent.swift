import AppIntents
import Foundation

/// Opens a show's page in the app, from Spotlight, Siri, or Shortcuts.
public struct OpenShowIntent: OpenIntent {
    public static let title: LocalizedStringResource = "Open Show"
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Show")
    public var target: ShowEntity

    public init() {}

    public init(target: ShowEntity) {
        self.target = target
    }

    public func perform() async throws -> some IntentResult {
        try await WatchNextRegistry.service().open(target)
        return .result()
    }
}
