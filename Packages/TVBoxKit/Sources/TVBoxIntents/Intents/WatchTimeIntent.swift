import AppIntents
import Foundation

/// Says how many episodes and hours the member watched this year, last year, or in all.
public struct WatchTimeIntent: AppIntent {
    public static let title: LocalizedStringResource = "Watch Time"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Tells you how many episodes and hours of TV you watched.")
    @available(iOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Period", default: .thisYear)
    public var period: WatchTimePeriod

    public init() {}

    public init(period: WatchTimePeriod) {
        self.period = period
    }

    public func perform() async throws -> some IntentResult & ReturnsValue<Int> & ProvidesDialog {
        let summary = try await WatchNextRegistry.service().watchTime(period)
        return .result(value: summary.hours, dialog: IntentDialog(Self.dialog(for: summary)))
    }

    /// "In 2026 you watched 120 episodes, about 95 hours.", or that nothing was logged.
    static func dialog(for summary: WatchTimeSummary) -> LocalizedStringResource {
        guard summary.episodes > 0 else {
            guard let year = summary.year else {
                return LocalizedStringResource("You haven't logged any episodes yet.", bundle: IntentsText.bundle)
            }
            return LocalizedStringResource("You haven't logged any episodes in \(String(year)).", bundle: IntentsText.bundle)
        }
        guard let year = summary.year else {
            return LocalizedStringResource(
                "You've watched \(summary.episodes) episodes, about \(summary.hours) hours.", bundle: IntentsText.bundle
            )
        }
        return LocalizedStringResource(
            "In \(String(year)) you watched \(summary.episodes) episodes, about \(summary.hours) hours.", bundle: IntentsText.bundle
        )
    }
}
