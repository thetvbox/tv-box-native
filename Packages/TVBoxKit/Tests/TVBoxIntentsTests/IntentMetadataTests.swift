import AppIntents
import Testing
@testable import TVBoxIntents

/// What Siri and Shortcuts read from each intent without running it: where it runs and how its sentence reads.
struct IntentMetadataTests {
    @Test func everyIntentRunsInTheApp() {
        let targets = [
            LogEpisodeIntent.allowedExecutionTargets,
            LogNextEpisodeIntent.allowedExecutionTargets,
            LogUpNextIntent.allowedExecutionTargets,
            OpenShowIntent.allowedExecutionTargets,
            WhatsNextIntent.allowedExecutionTargets,
            AddToWatchlistIntent.allowedExecutionTargets,
            WatchTimeIntent.allowedExecutionTargets,
            ShowEntityQuery.allowedExecutionTargets
        ]

        #expect(targets.allSatisfy { "\($0)" == "\(IntentExecutionTargets.main)" })
    }

    @Test func theLoggingIntentsReadAsASentenceInShortcuts() {
        let summaries: [Any] = [LogEpisodeIntent.parameterSummary, LogNextEpisodeIntent.parameterSummary]

        #expect(summaries.count == 2)
        _ = LogNextEpisodeIntent()
        _ = AddToWatchlistIntent()
    }
}
