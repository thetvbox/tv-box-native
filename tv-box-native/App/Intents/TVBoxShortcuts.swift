import AppIntents
import TVBoxIntents

/// The phrases Siri and Spotlight offer for TV Box without any setup.
struct TVBoxShortcuts: AppShortcutsProvider {
    static let shortcutTileColor = ShortcutTileColor.navy

    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: LogNextEpisodeIntent(),
            phrases: [
                "Log the next episode of \(\.$show) in \(.applicationName)",
                "Mark \(\.$show) watched in \(.applicationName)",
                "I watched \(\.$show) in \(.applicationName)"
            ],
            shortTitle: "Log Next Episode",
            systemImageName: "checkmark.circle"
        )
        AppShortcut(
            intent: WhatsNextIntent(),
            phrases: [
                "What's next in \(.applicationName)",
                "What should I watch in \(.applicationName)",
                "What's up next in \(.applicationName)"
            ],
            shortTitle: "What's Next",
            systemImageName: "play.tv"
        )
        AppShortcut(
            intent: LogUpNextIntent(),
            phrases: ["Log my next episode in \(.applicationName)", "I watched my next episode in \(.applicationName)"],
            shortTitle: "Log Up Next",
            systemImageName: "checkmark.rectangle.stack"
        )
        AppShortcut(
            intent: AddToWatchlistIntent(),
            phrases: [
                "Add \(\.$show) to my watchlist in \(.applicationName)",
                "Save \(\.$show) in \(.applicationName)",
                "Add this to my \(.applicationName) watchlist"
            ],
            shortTitle: "Add to Watchlist",
            systemImageName: "bookmark"
        )
        AppShortcut(
            intent: WatchTimeIntent(),
            phrases: [
                "How much TV did I watch in \(.applicationName)",
                "How much TV did I watch \(\.$period) in \(.applicationName)",
                "My watch time in \(.applicationName)"
            ],
            shortTitle: "Watch Time",
            systemImageName: "clock"
        )
        AppShortcut(
            intent: OpenShowIntent(),
            phrases: ["Open \(\.$target) in \(.applicationName)", "Show me \(\.$target) in \(.applicationName)"],
            shortTitle: "Open Show",
            systemImageName: "tv"
        )
    }
}

/// Lets the system find the intents and entities the TV Box package defines.
struct TVBoxAppIntents: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] {
        [TVBoxIntentsPackage.self]
    }
}
