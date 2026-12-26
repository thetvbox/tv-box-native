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
    private var working: Task<Void, Never>?

    init(publisher: UpNextPublisher) {
        self.publisher = publisher
    }

    /// Publishes Home as it stands, in place of any older state still on its way out.
    func sync(_ home: HomeModel) async {
        await inOrder { await $0.publish(home) }
    }

    func signedOut() async {
        await inOrder { glance in
            glance.indexed = []
            await glance.publisher.publish([], isSignedIn: false)
            await glance.index.clear()
        }
    }

    /// Waits until Home can tell what's next, so a launch doesn't flash an empty Up Next onto the widgets.
    private func publish(_ home: HomeModel) async {
        guard home.phase == .loaded else { return }
        if let waiting = home.episodesWaiting { await publisher.publish(waiting, isSignedIn: true) }
        let tracked = home.trackedShows
        guard !Task.isCancelled, tracked != indexed else { return }
        await index.replace(with: tracked)
        guard !Task.isCancelled else { return }
        indexed = tracked
        TVBoxShortcuts.updateAppShortcutParameters()
    }

    /// Runs one update at a time and cuts short the one before, so the newest always lands last.
    private func inOrder(_ work: @escaping @MainActor (GlanceSync) async -> Void) async {
        let previous = working
        previous?.cancel()
        let next = Task {
            await previous?.value
            guard !Task.isCancelled else { return }
            await work(self)
        }
        working = next
        await next.value
    }
}
