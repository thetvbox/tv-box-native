import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ListItemsStoreTests {
    private let listID = UUID()
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)

    private func makeStore(items: [ShowListItem] = []) -> (ListItemsStore, FakeListsBackend) {
        let backend = FakeListsBackend(items: items)
        return (ListItemsStore(backend: backend, listID: listID), backend)
    }

    @Test func loadingReadsTheListsShows() async {
        let (store, _) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1), DataFixtures.listItem(list: UUID(), show: 2)])
        await store.load()

        #expect(store.phase == .loaded)
        #expect(store.items.map(\.showID) == [1])
    }

    @Test func reorderingSavesTheNewOrderAndPutsTheOldOneBackIfSavingFails() async {
        let shows = [1, 2, 3].map { DataFixtures.listItem(list: listID, show: $0) }
        let (store, backend) = makeStore(items: shows)
        await store.load()

        #expect(await store.reorder([3, 1, 2]))
        #expect(store.items.map(\.showID) == [3, 1, 2])
        #expect(backend.reorders == [[3, 1, 2]])
        #expect(await store.reorder([3, 1, 2]))
        #expect(backend.reorders.count == 1)

        backend.failure = TestError()
        #expect(await store.reorder([2, 3, 1]) == false)
        #expect(store.items.map(\.showID) == [3, 1, 2])
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.load()
        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aCancelledLoadIsNotAFailure() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1)])
        backend.failure = CancellationError()
        await store.load()
        #expect(store.phase == .idle)
        #expect(store.errorMessage == nil)

        backend.failure = nil
        await store.load()
        backend.failure = URLError(.cancelled)
        await store.load()
        #expect(store.phase == .loaded)
        #expect(store.items.count == 1)
    }

    @Test func addingPutsTheShowFirstAndSavesIt() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 2)])
        await store.load()

        #expect(await store.add(show: show, at: .now))

        #expect(store.items.map(\.showID) == [1, 2])
        #expect(backend.addedShows.map(\.showID) == [1])
    }

    @Test func addingAShowAlreadyOnTheListChangesNothing() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1)])
        await store.load()

        #expect(await store.add(show: show, at: Date(timeIntervalSince1970: 0)))

        #expect(store.items.count == 1)
        #expect(backend.addedShows.isEmpty)
    }

    @Test func aFailedAddRestoresTheItems() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        #expect(await !store.add(show: show, at: Date(timeIntervalSince1970: 0)))

        #expect(store.items.isEmpty)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func removingTakesTheShowOffTheList() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1)])
        await store.load()

        #expect(await store.remove(showID: 1))

        #expect(store.items.isEmpty)
        #expect(backend.removedShows == [1])
        #expect(store.undo.current == nil)
    }

    @Test func removingAShowThatIsNotOnTheListSucceedsQuietly() async {
        let (store, backend) = makeStore()
        #expect(await store.remove(showID: 9))
        #expect(backend.removedShows.isEmpty)
    }

    @Test func aFailedRemovalBringsTheShowBack() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1)])
        await store.load()
        backend.failure = TestError()

        #expect(await !store.remove(showID: 1, undoMessage: "Removed"))

        #expect(store.items.count == 1)
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.undo.current == nil)
    }

    @Test func undoingARemovalPutsTheShowBack() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1, name: "Severance")])
        await store.load()
        await store.remove(showID: 1, undoMessage: "Removed")
        #expect(store.undo.current?.message == "Removed")

        await store.undo.perform()

        #expect(store.items.map(\.showName) == ["Severance"])
        #expect(backend.addedShows.map(\.showID) == [1])
    }

    @Test func anUndoThatFailsSaysWhy() async {
        let (store, backend) = makeStore(items: [DataFixtures.listItem(list: listID, show: 1, name: "Severance")])
        await store.load()
        await store.remove(showID: 1, undoMessage: "Removed")
        backend.failure = URLError(.notConnectedToInternet)

        await store.undo.perform()

        #expect(store.items.isEmpty)
        #expect(store.undo.current?.canUndo == false)
        #expect(store.undo.current?.message.contains(DataError.message(for: URLError(.notConnectedToInternet))) == true)
    }

    @Test func undoPutsTheShowBackWhereItWasAndTellsWhoeverFollowsTheList() async {
        let undo = UndoSlot()
        var store: ListItemsStore? = ListItemsStore(
            backend: FakeListsBackend(items: [
                DataFixtures.listItem(list: listID, show: 1, at: "2026-03-01T00:00:00Z"),
                DataFixtures.listItem(list: listID, show: 2, at: "2026-02-01T00:00:00Z"),
                DataFixtures.listItem(list: listID, show: 3, at: "2026-01-01T00:00:00Z")
            ]),
            listID: listID,
            undo: undo
        )
        var reported: [Int] = []
        store?.onItemsChange = { reported = $0.map(\.showID) }
        await store?.load()
        await store?.remove(showID: 2, undoMessage: "Removed")
        #expect(reported == [1, 3])
        let kept = store
        store = nil

        await undo.perform()

        #expect(kept?.items.map(\.showID) == [1, 2, 3])
        #expect(reported == [1, 2, 3])
    }
}
