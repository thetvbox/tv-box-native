import AppIntents
import Foundation

/// Saves a show to the watchlist, including the one on screen when the member says "add this to my watchlist".
public struct AddToWatchlistIntent: AppIntent {
    public static let title: LocalizedStringResource = "Add to Watchlist"
    // periphery:ignore - the system reads it from the intent's metadata
    public static let description = IntentDescription("Saves a show to your TV Box watchlist.")
    @available(iOS 27, *)
    public static var allowedExecutionTargets: IntentExecutionTargets { .main }

    @Parameter(title: "Show")
    public var show: ShowEntity

    public init() {}

    public init(show: ShowEntity) {
        self.show = show
    }

    public func perform() async throws -> some IntentResult & ProvidesDialog {
        let added = try await WatchNextRegistry.service().addToWatchlist(show)
        let dialog = added
            ? LocalizedStringResource("Added \(show.name) to your watchlist.", bundle: IntentsText.bundle)
            : LocalizedStringResource("\(show.name) is already on your watchlist.", bundle: IntentsText.bundle)
        return .result(dialog: IntentDialog(dialog))
    }
}
