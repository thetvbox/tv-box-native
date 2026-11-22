import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ShowRowStoreTests {
    private let userID = DataFixtures.userID
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)

    private func makeStore(
        rows: [WatchlistItem] = [],
        undo: UndoSlot = UndoSlot()
    ) -> (ShowRowStore<WatchlistItem>, FakeShowRowBackend<WatchlistItem>) {
        let backend = FakeShowRowBackend(rows: rows)
        return (ShowRowStore(backend: backend, userID: userID, undo: undo), backend)
    }

    private func draft(show: ShowRef? = nil) -> WatchlistItem {
        WatchlistItem.draft(userID: userID, show: show ?? self.show, at: Date(timeIntervalSince1970: 0))
    }

    @Test func loadingReadsTheUsersRows() async {
        let others = DataFixtures.watchlistItem(user: DataFixtures.otherUserID, show: 2)
        let (store, _) = makeStore(rows: [DataFixtures.watchlistItem(show: 1), others])
        #expect(store.phase == .idle)

        await store.load()

        #expect(store.phase == .loaded)
        #expect(store.rows.map(\.showID) == [1])
        #expect(store.contains(showID: 1))
        #expect(!store.contains(showID: 2))
        #expect(store.row(forShow: 1)?.showID == 1)
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        await store.load()

        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.rows.isEmpty)
    }

    @Test func savingShowsTheRowBeforeTheServerAnswers() async {
        let (store, backend) = makeStore()
        let gate = AsyncGate()
        backend.gate = gate

        let saving = Task { await store.save(draft()) }
        #expect(await eventually { store.contains(showID: 1) })

        await gate.open()
        #expect(await saving.value)
        #expect(backend.upserted.map(\.showID) == [1])
    }

    @Test func aReadThatOverlapsASaveDoesNotUndoIt() async {
        let (store, backend) = makeStore()
        let gate = AsyncGate()
        backend.fetchGate = gate

        let loading = Task { await store.load() }
        await gate.arrival()
        await store.save(draft())
        await gate.open()
        await loading.value

        #expect(store.contains(showID: 1))
        #expect(store.phase == .loaded)
    }

    @Test func savingKeepsTheRowTheServerReturned() async {
        let (store, backend) = makeStore()
        let stored = DataFixtures.watchlistItem(show: 1, name: "From server")
        backend.upsertResult = stored

        await store.save(draft())

        #expect(store.row(forShow: 1)?.showName == "From server")
    }

    @Test func savingReplacesTheEarlierRowForTheShow() async {
        let (store, _) = makeStore(rows: [DataFixtures.watchlistItem(show: 1), DataFixtures.watchlistItem(show: 2)])
        await store.load()

        await store.save(draft())

        #expect(store.rows.map(\.showID) == [1, 2])
        #expect(store.rows.first?.showName == "Severance")
    }

    @Test func aFailedSaveRestoresTheRowsAndReportsTheError() async {
        let (store, backend) = makeStore(rows: [DataFixtures.watchlistItem(show: 2)])
        await store.load()
        backend.failure = TestError()

        let saved = await store.save(draft(), undoMessage: "Added")

        #expect(!saved)
        #expect(store.rows.map(\.showID) == [2])
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.undo.current == nil)
    }

    @Test func savingWithoutAMessageOffersNoUndo() async {
        let (store, _) = makeStore()
        await store.save(draft())
        #expect(store.undo.current == nil)
    }

    @Test func undoingANewSaveRemovesTheRow() async {
        let (store, backend) = makeStore()
        await store.save(draft(), undoMessage: "Added")
        #expect(store.undo.current?.message == "Added")

        await store.undo.perform()

        #expect(!store.contains(showID: 1))
        #expect(backend.deleted == [1])
    }

    @Test func undoingAReplacementRestoresThePreviousRow() async {
        let (store, backend) = makeStore(rows: [DataFixtures.watchlistItem(show: 1, name: "Before")])
        await store.load()
        await store.save(draft(), undoMessage: "Changed")

        await store.undo.perform()

        #expect(store.row(forShow: 1)?.showName == "Before")
        #expect(backend.upserted.last?.showName == "Before")
    }

    @Test func removingDeletesTheRow() async {
        let (store, backend) = makeStore(rows: [DataFixtures.watchlistItem(show: 1)])
        await store.load()

        let removed = await store.remove(showID: 1)

        #expect(removed)
        #expect(store.rows.isEmpty)
        #expect(backend.deleted == [1])
        #expect(store.undo.current == nil)
    }

    @Test func removingAShowThatIsNotThereSucceedsQuietly() async {
        let (store, backend) = makeStore()
        #expect(await store.remove(showID: 9))
        #expect(backend.deleted.isEmpty)
    }

    @Test func aFailedRemovalBringsTheRowBack() async {
        let (store, backend) = makeStore(rows: [DataFixtures.watchlistItem(show: 1)])
        await store.load()
        backend.failure = TestError()

        let removed = await store.remove(showID: 1, undoMessage: "Removed")

        #expect(!removed)
        #expect(store.contains(showID: 1))
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.undo.current == nil)
    }

    @Test func undoingARemovalSavesTheRowAgain() async {
        let (store, backend) = makeStore(rows: [DataFixtures.watchlistItem(show: 1, name: "Severance")])
        await store.load()
        await store.remove(showID: 1, undoMessage: "Removed")
        #expect(store.undo.current?.message == "Removed")

        await store.undo.perform()

        #expect(store.row(forShow: 1)?.showName == "Severance")
        #expect(backend.upserted.map(\.showID) == [1])
    }

    @Test func undoingARemovalPutsTheRowBackInItsPlace() async {
        let rows = [1, 2, 3].map { DataFixtures.watchlistItem(show: $0) }
        let (store, _) = makeStore(rows: rows)
        await store.load()
        await store.remove(showID: 2, undoMessage: "Removed")

        await store.undo.perform()

        #expect(store.rows.map(\.showID) == [1, 2, 3])
    }

    @Test func aFailedReplacementPutsTheOldRowBackInItsPlace() async {
        let rows = [1, 2, 3].map { DataFixtures.watchlistItem(show: $0) }
        let (store, backend) = makeStore(rows: rows)
        await store.load()
        backend.failure = TestError()

        await store.save(draft(show: ShowRef(id: 3, name: "Again", posterPath: nil)))

        #expect(store.rows.map(\.showID) == [1, 2, 3])
    }

    @Test func anErrorCanBeDismissed() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.save(draft())
        #expect(store.errorMessage != nil)

        store.dismissError()

        #expect(store.errorMessage == nil)
    }

    @Test func aSuccessfulChangeClearsAnEarlierError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.save(draft())
        #expect(store.errorMessage != nil)

        backend.failure = nil
        await store.save(draft())

        #expect(store.errorMessage == nil)
    }
}
