import AppIntents
import TVBoxData
import TVBoxHome
import TVBoxIntents

/// Keeps the widgets, Spotlight, and Siri's suggested shows in step with Home, and clears them when the member signs out.
@MainActor
final class GlanceSync {
    private let publisher: UpNextPublisher
    private let index = ShowIndex()
    private var indexed: [ShowEntity] = []

    init(publisher: UpNextPublisher) {
        self.publisher = publisher
    }

    /// Publishes once Home has loaded, so a launch doesn't flash an empty Up Next onto the widgets.
    func sync(_ home: HomeModel) async {
        guard home.phase == .loaded else { return }
        await publisher.publish(home.episodesWaiting, isSignedIn: true)
        let tracked = home.trackedShows
        guard tracked != indexed else { return }
        indexed = tracked
        await index.replace(with: tracked)
        TVBoxShortcuts.updateAppShortcutParameters()
    }

    func signedOut() async {
        indexed = []
        await publisher.publish([], isSignedIn: false)
        await index.clear()
    }
}
