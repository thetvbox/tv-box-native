import Foundation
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

    /// Posters come from TMDB over the network, and every widget and control redraws through WidgetCenter.
    public static let live = UpNextPublisher(
        fetchPoster: { url in try? await URLSession.shared.data(from: url).0 },
        reloadWidgets: { WidgetCenter.shared.reloadAllTimelines() }
    )

    public func publish(_ episodes: [WaitingEpisode], isSignedIn: Bool, now: Date = .now) async {
        let current = store.load()
        guard current.episodes != episodes || current.isSignedIn != isSignedIn else { return }
        for episode in episodes.prefix(IntentsConstants.glanceLimit) where !store.hasPoster(showID: episode.showID) {
            if let url = TmdbImage.poster(episode.posterPath), let data = await fetchPoster(url) {
                try? store.savePoster(data, showID: episode.showID)
            }
        }
        try? store.save(UpNextSnapshot(episodes: episodes, isSignedIn: isSignedIn, updated: now))
        reloadWidgets()
    }
}
