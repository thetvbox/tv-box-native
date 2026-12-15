import Foundation
import os
import TVBoxData
import WidgetKit

/// Hands the widgets a fresh snapshot of what's up next, with posters they can draw, and asks them to redraw only when it changed.
public struct UpNextPublisher: Sendable {
    private let store: UpNextStore
    private let fetchPoster: @Sendable (URL) async -> Data?
    private let reloadWidgets: @Sendable () -> Void

    public init(
        store: UpNextStore = UpNextStore(),
        fetchPoster: @escaping @Sendable (URL) async -> Data?,
        reloadWidgets: @escaping @Sendable () -> Void
    ) {
        self.store = store
        self.fetchPoster = fetchPoster
        self.reloadWidgets = reloadWidgets
    }

    /// Posters come from TMDB over the network, and every widget and control redraws through WidgetCenter and ControlCenter.
    public static let live = UpNextPublisher(fetchPoster: downloadPoster, reloadWidgets: reloadEverything)

    /// A poster's bytes from TMDB, or nothing when the network or TMDB doesn't answer with one.
    nonisolated static func downloadPoster(_ url: URL) async -> Data? {
        guard let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == IntentsConstants.okStatus else { return nil }
        return data
    }

    nonisolated static func reloadEverything() {
        WidgetCenter.shared.reloadAllTimelines()
        ControlCenter.shared.reloadAllControls()
    }

    /// Saves what the widgets can show, comparing only that much so changes further down the list don't redraw them.
    public func publish(_ episodes: [WaitingEpisode], isSignedIn: Bool, now: Date = .now) async {
        let shown = Array(episodes.prefix(IntentsConstants.glanceLimit))
        let current = store.load()
        guard current.episodes != shown || current.isSignedIn != isSignedIn else { return }
        for episode in shown where !store.hasPoster(showID: episode.showID) {
            if let url = TmdbImage.poster(episode.posterPath), let data = await fetchPoster(url) {
                do {
                    try store.savePoster(data, showID: episode.showID)
                } catch {
                    Self.logger.error("A widget poster wasn't saved: \(error.localizedDescription, privacy: .public)")
                }
            }
        }
        do {
            try store.save(UpNextSnapshot(episodes: shown, isSignedIn: isSignedIn, updated: now))
        } catch {
            Self.logger.error("The widget snapshot wasn't saved: \(error.localizedDescription, privacy: .public)")
            return
        }
        reloadWidgets()
    }

    private static let logger = Logger(subsystem: IntentsConstants.logSubsystem, category: IntentsConstants.logCategory)
}
