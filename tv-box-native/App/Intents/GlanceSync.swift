import AppIntents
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

    func sync(_ home: HomeModel) async {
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
