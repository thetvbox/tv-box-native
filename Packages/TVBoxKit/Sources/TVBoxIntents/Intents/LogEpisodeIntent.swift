import AppIntents
import Foundation

/// Marks one episode of a show watched by its season and number, such as "Severance, season 1, episode 3".
public struct LogEpisodeIntent: AppIntent {
    public static let title: LocalizedStringResource = "Log Episode"
    public static let description = IntentDescription("Marks an episode of a show as watched.")
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Show")
    public var show: ShowEntity

    @Parameter(title: "Season")
    public var season: Int

    @Parameter(title: "Episode")
    public var number: Int

    public init() {}

    public static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$show) season \(\.$season) episode \(\.$number)")
    }

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let marked = try await WatchNextRegistry.service().markWatched(show, season: season, number: number)
        return .result(dialog: IntentDialog(marked.summary))
    }
}
