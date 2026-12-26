import Foundation
import Synchronization
import Testing
@testable import TVBoxIntents

struct UpNextStoreTests {
    private let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)

    @Test func nothingWrittenReadsAsEmpty() {
        #expect(UpNextStore(folder: folder).load() == .empty)
        #expect(!UpNextStore().hasPoster(showID: -1))
    }

    @Test func aSnapshotIsKeptTrimmedToWhatAWidgetShows() throws {
        let store = UpNextStore(folder: folder)
        let many = (1...10).map { _ in IntentFixtures.severance }

        try store.save(UpNextSnapshot(episodes: many, isSignedIn: true))

        #expect(store.load().episodes.count == IntentsConstants.glanceLimit)
        #expect(store.load().isSignedIn)
    }

    @Test func postersAreKeptBesideTheSnapshot() throws {
        let store = UpNextStore(folder: folder)

        try store.savePoster(Data([1, 2, 3]), showID: 7)

        #expect(store.hasPoster(showID: 7))
        #expect(store.posterURL(showID: 7).lastPathComponent == "7.jpg")
    }

    @Test func publishingFetchesMissingPostersAndRedrawsOnlyOnChange() async {
        let store = UpNextStore(folder: folder)
        let reloads = Mutex(0)
        let fetched = Mutex<[URL]>([])
        let publisher = UpNextPublisher(
            store: store,
            fetchPoster: { url in
                fetched.withLock { $0.append(url) }
                return Data([9])
            },
            reloadWidgets: { reloads.withLock { $0 += 1 } }
        )

        await publisher.publish([IntentFixtures.severance, IntentFixtures.bear], isSignedIn: true)
        await publisher.publish([IntentFixtures.severance, IntentFixtures.bear], isSignedIn: true)
        await publisher.publish([], isSignedIn: false)

        #expect(reloads.withLock { $0 } == 2)
        #expect(fetched.withLock { $0.count } == 1)
        #expect(!store.hasPoster(showID: 1), "signing out takes the posters too")
        #expect(!store.load().isSignedIn)
        _ = UpNextPublisher.live
    }

    @Test func changesBeyondWhatAWidgetShowsDoNotRedrawIt() async {
        let reloads = Mutex(0)
        let publisher = UpNextPublisher(
            store: UpNextStore(folder: folder),
            fetchPoster: { _ in nil },
            reloadWidgets: { reloads.withLock { $0 += 1 } }
        )
        let shown = Array(repeating: IntentFixtures.severance, count: IntentsConstants.glanceLimit)

        await publisher.publish(shown + [IntentFixtures.bear], isSignedIn: true)
        await publisher.publish(shown, isSignedIn: true)

        #expect(reloads.withLock { $0 } == 1)
    }

    @Test func aPosterOnlyComesFromAWebServerThatSaysOK() async throws {
        try Data([1]).write(to: folder)

        #expect(await UpNextPublisher.downloadPoster(folder) == nil)
    }

    @Test func aFolderThatCantBeWrittenLeavesTheWidgetsAsTheyWere() async throws {
        try Data().write(to: folder)
        let reloads = Mutex(0)
        let publisher = UpNextPublisher(
            store: UpNextStore(folder: folder),
            fetchPoster: { _ in Data([9]) },
            reloadWidgets: { reloads.withLock { $0 += 1 } }
        )

        await publisher.publish([IntentFixtures.severance], isSignedIn: true)

        #expect(reloads.withLock { $0 } == 0)
    }

    @Test func spotlightCanBeFilledAndCleared() async {
        await ShowIndex().replace(with: [IntentFixtures.severance.show])
        await ShowIndex().clear()
    }
}
