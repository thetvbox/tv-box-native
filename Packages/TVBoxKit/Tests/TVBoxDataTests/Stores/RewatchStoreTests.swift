import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct RewatchStoreTests {
    private let userID = DataFixtures.userID
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)

    private func makeStore(rewatches: [ShowRewatch] = []) -> (RewatchStore, FakeRewatchBackend) {
        let backend = FakeRewatchBackend(rewatches: rewatches)
        return (RewatchStore(backend: backend, userID: userID), backend)
    }

    @Test func loadingReadsTheUsersRewatchesAndCountsThemPerShow() async {
        let (store, _) = makeStore(rewatches: [DataFixtures.rewatch(show: 1), DataFixtures.rewatch(show: 1), DataFixtures.rewatch(show: 2)])
        await store.load()

        #expect(store.phase == .loaded)
        #expect(store.count(forShow: 1) == 2)
        #expect(store.count(forShow: 2) == 1)
        #expect(store.count(forShow: 3) == 0)
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.load()
        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func addingLogsARewatchAtTheTop() async {
        let (store, backend) = makeStore(rewatches: [DataFixtures.rewatch(show: 2)])
        await store.load()

        let added = await store.add(show: show, at: Date(timeIntervalSince1970: 0))

        #expect(added)
        #expect(store.rewatches.map(\.showID) == [1, 2])
        #expect(backend.inserted.count == 1)
        #expect(store.undo.current == nil)
    }

    @Test func addingKeepsTheRowTheServerReturned() async {
        let (store, backend) = makeStore()
        backend.insertResult = DataFixtures.rewatch(show: 1, name: "From server")
        await store.add(show: show, at: Date(timeIntervalSince1970: 0))
        #expect(store.rewatches.first?.showName == "From server")
    }

    @Test func undoingAnAddDeletesTheRewatch() async {
        let (store, backend) = makeStore()
        await store.add(show: show, at: Date(timeIntervalSince1970: 0), undoMessage: "Logged")
        #expect(store.undo.current?.message == "Logged")

        await store.undo.perform()

        #expect(store.rewatches.isEmpty)
        #expect(backend.deleted.count == 1)
    }

    @Test func aFailedAddRestoresTheRewatches() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()

        let added = await store.add(show: show, at: Date(timeIntervalSince1970: 0), undoMessage: "Logged")

        #expect(!added)
        #expect(store.rewatches.isEmpty)
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.undo.current == nil)
    }

    @Test func removingDeletesTheRewatch() async {
        let rewatch = DataFixtures.rewatch(show: 1)
        let (store, backend) = makeStore(rewatches: [rewatch])
        await store.load()

        #expect(await store.remove(id: rewatch.id))

        #expect(store.rewatches.isEmpty)
        #expect(backend.deleted == [rewatch.id])
    }

    @Test func aFailedRemovalBringsTheRewatchBack() async {
        let rewatch = DataFixtures.rewatch(show: 1)
        let (store, backend) = makeStore(rewatches: [rewatch])
        await store.load()
        backend.failure = TestError()

        #expect(await !store.remove(id: rewatch.id))

        #expect(store.rewatches == [rewatch])
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func removingARewatchOffersToLogItAgain() async {
        let rewatch = DataFixtures.rewatch(show: 1)
        let (store, backend) = makeStore(rewatches: [rewatch])
        await store.load()

        await store.remove(id: rewatch.id, undoMessage: "Removed")
        #expect(store.undo.current?.message == "Removed")
        #expect(store.rewatches.isEmpty)

        await store.undo.perform()

        #expect(store.rewatches.count == 1)
        #expect(backend.inserted.first?.rewatchedAt == rewatch.rewatchedAt)
        #expect(backend.inserted.first?.showID == 1)
    }

    @Test func removingARewatchThatIsNotThereDoesNothing() async {
        let (store, backend) = makeStore()
        await store.load()
        #expect(await store.remove(id: UUID()))
        #expect(backend.deleted.isEmpty)
    }
}
