import AppIntents
import Foundation

// periphery:ignore - logs one episode by season and number; Shortcuts and Siri find it only through its App Intents metadata
struct LogEpisodeIntent: AppIntent {
    static let title: LocalizedStringResource = "Log Episode"
    static let description = IntentDescription("Marks an episode of a show as watched.")
    @available(iOS 27, macOS 27, *)
    static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Show")
    var show: ShowEntity

    @Parameter(title: "Season")
    var season: Int

    @Parameter(title: "Episode")
    var number: Int

    init() {}

    static var parameterSummary: some ParameterSummary {
        Summary("Log \(\.$show) season \(\.$season) episode \(\.$number)")
    }

    func perform() async throws -> some IntentResult & ProvidesDialog {
        let marked = try await WatchNextRegistry.service().markWatched(show, season: season, number: number)
        return .result(dialog: marked.dialog)
    }
}
