import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct LibrarySnapshotTests {
    private let ratings = FakeShowRowBackend<ShowRating>()
    private let watched = FakeWatchedBackend()
    private let follows = FakeFollowsBackend()
    private let directory = URL.temporaryDirectory.appending(path: "LibrarySnapshotTests-\(UUID().uuidString)")
    private let other = DataFixtures.otherUserID

    private func makeLibrary() -> UserLibrary {
        UserLibrary(userID: DataFixtures.userID, backends: .fakes(watched: watched, ratings: ratings, follows: follows))
    }

    /// Built once, since fixtures with ids draw a fresh one each time.
    private let kept: LibrarySnapshot = {
        var kept = LibrarySnapshot()
        kept.ratings = [DataFixtures.showRating(show: 1, name: "Severance", rating: 5)]
        kept.watchlist = [DataFixtures.watchlistItem(show: 2, name: "The Bear")]
        kept.summaries = [DataFixtures.showSummary(show: 1, name: "Severance")]
        kept.rewatches = [DataFixtures.rewatch(show: 1, name: "Severance")]
        kept.following = [DataFixtures.follow(follower: DataFixtures.userID, followed: DataFixtures.otherUserID)]
        kept.dated = [DataFixtures.episode(show: 1, name: "Severance", episode: 1, at: "2026-03-01T12:00:00Z")]
        kept.undated = [DataFixtures.undatedSummary(show: 3, name: "Lost")]
        return kept
    }()

    @Test func aSnapshotSurvivesTheTripToDiskAndBackForItsMemberOnly() {
        let store = LibrarySnapshotStore(directory: directory)
        defer { store.removeAll() }

        store.write(kept, userID: DataFixtures.userID)

        #expect(store.read(userID: DataFixtures.userID) == kept)
        #expect(store.read(userID: other) == nil)
        store.removeAll()
        #expect(store.read(userID: DataFixtures.userID) == nil)
    }

    @Test func aStoreWithNowhereToKeepThingsKeepsNothing() {
        let store = LibrarySnapshotStore(directory: nil)
        store.write(kept, userID: DataFixtures.userID)
        store.removeAll()
        store.removeAll(except: [])
        #expect(store.read(userID: DataFixtures.userID) == nil)
    }

    @Test func someoneUnfollowedLeavesNothingBehind() {
        let store = LibrarySnapshotStore(directory: directory)
        defer { store.removeAll() }
        store.write(kept, userID: DataFixtures.userID)
        store.write(kept, userID: other)

        store.removeAll(except: [DataFixtures.userID])

        #expect(store.read(userID: DataFixtures.userID) == kept)
        #expect(store.read(userID: other) == nil)
    }

    @Test func aSnapshotThatCannotBeWrittenIsSkippedAndTheAppsStoreStartsEmptyForAStranger() throws {
        try Data("in the way".utf8).write(to: directory)
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = LibrarySnapshotStore(directory: directory)

        store.write(kept, userID: DataFixtures.userID)

        #expect(store.read(userID: DataFixtures.userID) == nil)
        #expect(LibrarySnapshotStore.standard().read(userID: UUID()) == nil)
    }

    @Test func anUnreadableSnapshotReadsAsNone() throws {
        let store = LibrarySnapshotStore(directory: directory)
        defer { store.removeAll() }
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data("not a snapshot".utf8).write(to: directory.appending(path: DataFixtures.userID.uuidString + ".json"))

        #expect(store.read(userID: DataFixtures.userID) == nil)
    }

    @Test func aRestoredLibraryShowsKeptRowsUntilItsReadsReplaceThem() async {
        let library = makeLibrary()
        #expect(!library.isRestored)

        library.restore(kept)

        #expect(library.isRestored)
        #expect(library.ratings.phase == .loaded)
        #expect(library.ratings.rows.map(\.showName) == ["Severance"])
        #expect(library.watchlist.rows.map(\.showName) == ["The Bear"])
        #expect(library.watched.summaries.map(\.showName) == ["Severance"])
        #expect(library.watched.summariesPhase == .loaded)
        #expect(library.rewatches.rewatches.count == 1)
        #expect(library.follows.isFollowing(other))
        var snapshot = kept
        snapshot.dated = []
        snapshot.undated = []
        #expect(library.snapshot == snapshot, "the library keeps all but the diary's rows, which are Profile's")

        ratings.rows = [DataFixtures.showRating(show: 9, name: "Andor", rating: 4)]
        await library.refresh(.always)
        #expect(library.ratings.rows.map(\.showName) == ["Andor"])
    }

    @Test func rowsAlreadyReadAreNeverReplacedByOlderKeptOnes() async {
        ratings.rows = [DataFixtures.showRating(show: 9, name: "Andor", rating: 4)]
        watched.summaries = [DataFixtures.showSummary(show: 9, name: "Andor")]
        let library = makeLibrary()
        await library.loadStatuses()
        await library.watched.loadSummaries()
        await library.lists.load()
        await library.follows.load()

        library.restore(kept)

        #expect(library.ratings.rows.map(\.showName) == ["Andor"])
        #expect(library.watched.summaries.map(\.showName) == ["Andor"])
        #expect(library.lists.lists.isEmpty)
        #expect(!library.follows.isFollowing(other))
        #expect(library.rewatches.rewatches.isEmpty)
    }

    @Test func aSnapshotReadAheadIsHandedOverOnceAndNeverKeptAfterwards() async {
        let store = LibrarySnapshotStore(directory: directory)
        defer { store.removeAll() }
        store.write(kept, userID: DataFixtures.userID)

        await store.readAhead(userID: DataFixtures.userID)
        var newer = kept
        newer.ratings = []
        store.write(newer, userID: DataFixtures.userID)

        #expect(store.read(userID: DataFixtures.userID) == kept, "the one read ahead")
        await store.readAhead(userID: DataFixtures.userID)
        #expect(store.read(userID: DataFixtures.userID) == newer)
        #expect(await store.readAside(userID: DataFixtures.userID) == newer)
    }

    @Test func aSnapshotReadAheadForSomeoneElseIsNeverHandedOver() async {
        let store = LibrarySnapshotStore(directory: directory)
        defer { store.removeAll() }
        store.write(kept, userID: DataFixtures.userID)

        await store.readAhead(userID: DataFixtures.userID)

        #expect(store.read(userID: other) == nil)
    }
}
