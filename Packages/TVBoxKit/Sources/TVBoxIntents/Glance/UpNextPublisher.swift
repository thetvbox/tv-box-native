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
    public func publish(_ episodes: [WaitingEpisode], isSignedIn: Bool) async {
        let snapshot = UpNextSnapshot(episodes: Array(episodes.prefix(IntentsConstants.glanceLimit)), isSignedIn: isSignedIn)
        let isNew = store.load() != snapshot
        let gotPosters = await fetchPosters(for: snapshot.episodes)
        guard isNew || gotPosters, !Task.isCancelled else { return }
        do {
            try store.save(snapshot)
        } catch {
            Self.logger.error("The widget snapshot wasn't saved: \(error.localizedDescription, privacy: .public)")
            return
        }
        store.removePosters(except: Set(snapshot.episodes.map(\.showID)))
        reloadWidgets()
    }

    /// Keeps the posters still missing; true when at least one arrived.
    private func fetchPosters(for episodes: [WaitingEpisode]) async -> Bool {
        var arrived = false
        for episode in episodes where !store.hasPoster(showID: episode.showID) {
            guard let url = TmdbImage.poster(episode.posterPath), let data = await fetchPoster(url) else { continue }
            do {
                try store.savePoster(data, showID: episode.showID)
                arrived = true
            } catch {
                Self.logger.error("A widget poster wasn't saved: \(error.localizedDescription, privacy: .public)")
            }
        }
        return arrived
    }

    private static let logger = Logger(subsystem: IntentsConstants.logSubsystem, category: IntentsConstants.logCategory)
}
