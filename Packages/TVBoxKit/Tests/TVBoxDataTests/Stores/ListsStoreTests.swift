import Foundation
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct ListsStoreTests {
    private let userID = DataFixtures.userID
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)
    private let list = DataFixtures.list(name: "Favourites")

    private func makeStore(count: Int = 2) -> (ListsStore, FakeListsBackend) {
        let backend = FakeListsBackend(lists: [ShowListSummary(list: list, itemCount: count)])
        return (ListsStore(backend: backend, userID: userID), backend)
    }

    @Test func loadingReadsTheUsersLists() async {
        let (store, _) = makeStore()
        await store.load()

        #expect(store.phase == .loaded)
        #expect(store.lists.map(\.itemCount) == [2])
    }

    @Test func aFailedLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.load()
        #expect(store.phase == .failed)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func loadingMembershipReadsTheListsHoldingTheShow() async {
        let (store, backend) = makeStore()
        backend.membership = [list.id]
        await store.loadMembership(showID: 1)
        #expect(store.isMember(showID: show.id, ofList: list.id))
    }

    @Test func aFailedMembershipLoadReportsTheError() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        await store.loadMembership(showID: 1)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func creatingAListPutsItFirstWithNoShows() async {
        let (store, _) = makeStore()
        await store.load()

        let created = await store.create(name: "Comfort")

        #expect(created?.name == "Comfort")
        #expect(store.lists.first?.list.name == "Comfort")
        #expect(store.lists.first?.itemCount == 0)
        #expect(store.lists.count == 2)
    }

    @Test func aFailedCreateReturnsNil() async {
        let (store, backend) = makeStore()
        backend.failure = TestError()
        #expect(await store.create(name: "Comfort") == nil)
        #expect(store.errorMessage == DataError.message(for: TestError()))
        #expect(store.lists.isEmpty)
    }

    @Test func deletingRemovesTheList() async {
        let (store, backend) = makeStore()
        await store.load()

        #expect(await store.delete(id: list.id))

        #expect(store.lists.isEmpty)
        #expect(backend.deletedLists == [list.id])
    }

    @Test func aFailedDeleteBringsTheListBack() async {
        let (store, backend) = makeStore()
        await store.load()
        backend.failure = TestError()

        #expect(await !store.delete(id: list.id))

        #expect(store.lists.count == 1)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func togglingAddsTheShowAndCountsIt() async {
        let (store, backend) = makeStore(count: 2)
        await store.load()

        let toggled = await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0))

        #expect(toggled)
        #expect(store.isMember(showID: show.id, ofList: list.id))
        #expect(store.lists.first?.itemCount == 3)
        #expect(backend.addedShows.map(\.showID) == [1])
    }

    @Test func togglingAMemberTakesTheShowOffAndCountsIt() async {
        let (store, backend) = makeStore(count: 2)
        backend.membership = [list.id]
        await store.load()
        await store.loadMembership(showID: 1)

        await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0))

        #expect(!store.isMember(showID: show.id, ofList: list.id))
        #expect(store.lists.first?.itemCount == 1)
        #expect(backend.removedShows == [1])
    }

    @Test func theCountNeverGoesBelowZero() async {
        let (store, backend) = makeStore(count: 0)
        backend.membership = [list.id]
        await store.load()
        await store.loadMembership(showID: 1)

        await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0))

        #expect(store.lists.first?.itemCount == 0)
    }

    @Test func togglingOtherListsLeavesTheirCountsAlone() async {
        let (store, _) = makeStore(count: 2)
        await store.load()
        await store.toggle(show: show, onList: UUID(), at: Date(timeIntervalSince1970: 0))
        #expect(store.lists.first?.itemCount == 2)
    }

    @Test func aFailedToggleRestoresMembershipAndCounts() async {
        let (store, backend) = makeStore(count: 2)
        await store.load()
        backend.failure = TestError()

        let toggled = await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0))

        #expect(!toggled)
        #expect(!store.isMember(showID: show.id, ofList: list.id))
        #expect(store.lists.first?.itemCount == 2)
        #expect(store.errorMessage == DataError.message(for: TestError()))
    }

    @Test func aSecondToggleOfTheSameListIsIgnoredWhileTheFirstIsSaving() async {
        let (store, backend) = makeStore()
        await store.load()
        backend.yieldsBeforeSaving = true
        let date = Date(timeIntervalSince1970: 0)

        async let first = store.toggle(show: show, onList: list.id, at: date)
        async let second = store.toggle(show: show, onList: list.id, at: date)
        let results = await (first, second)

        #expect(results.0 && results.1)
        #expect(store.errorMessage == nil)
        #expect(backend.addedShows.count == 1)
        #expect(backend.removedShows.isEmpty)
        #expect(store.isMember(showID: show.id, ofList: list.id))
        #expect(store.lists.first?.itemCount == 3)
    }

    @Test func removingAShowOffersToPutItBack() async {
        let (store, backend) = makeStore(count: 2)
        backend.membership = [list.id]
        await store.load()
        await store.loadMembership(showID: 1)

        await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0), undoMessage: "Removed")
        #expect(store.undo.current?.message == "Removed")
        #expect(!store.isMember(showID: show.id, ofList: list.id))

        await store.undo.perform()

        #expect(store.isMember(showID: show.id, ofList: list.id))
        #expect(store.lists.first?.itemCount == 2)
        #expect(backend.addedShows.map(\.showID) == [1])
    }

    @Test func addingAShowOffersNoUndo() async {
        let (store, _) = makeStore()
        await store.load()
        await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0), undoMessage: "Removed")
        #expect(store.undo.current == nil)
    }

    @Test func aFailedListDeletionBringsTheListBackWhereItWas() async {
        let first = DataFixtures.list(name: "First")
        let second = DataFixtures.list(name: "Second")
        let backend = FakeListsBackend(lists: [ShowListSummary(list: first, itemCount: 0), ShowListSummary(list: second, itemCount: 0)])
        let store = ListsStore(backend: backend, userID: userID)
        await store.load()
        backend.failure = TestError()

        #expect(await !store.delete(id: first.id))

        #expect(store.lists.map(\.list.id) == [first.id, second.id])
    }

    @Test func deletingAListThisStoreHasNotReadStillDeletesIt() async {
        let (store, backend) = makeStore()
        let other = UUID()
        #expect(await store.delete(id: other))
        #expect(backend.deletedLists == [other])
        backend.failure = TestError()
        #expect(!(await store.delete(id: UUID())))
        #expect(store.errorMessage != nil)
    }

    @Test func undoingARemovalDoesNothingWhenTheShowIsAlreadyBack() async {
        let (store, backend) = makeStore(count: 2)
        backend.membership = [list.id]
        await store.load()
        await store.loadMembership(showID: 1)
        let date = Date(timeIntervalSince1970: 0)

        await store.toggle(show: show, onList: list.id, at: date, undoMessage: "Removed")
        await store.toggle(show: show, onList: list.id, at: date)
        await store.undo.perform()

        #expect(store.isMember(showID: show.id, ofList: list.id))
        #expect(backend.removedShows == [1])
        #expect(backend.addedShows.count == 1)
    }

    @Test func reflectingAListsShowsSetsItsCountAndNewestFourPosters() async {
        let (store, _) = makeStore(count: 9)
        await store.load()
        let items = (1...5).map { DataFixtures.listItem(list: list.id, show: $0) }

        store.reflect(items, onList: list.id)
        store.reflect([], onList: UUID())

        #expect(store.lists.first?.itemCount == 5)
        #expect(store.lists.first?.coverPosterPaths.count == DataLimits.listCoverCount)
    }

    @Test func togglingKeepsTheListsCover() async {
        let backend = FakeListsBackend(lists: [ShowListSummary(list: list, itemCount: 1, coverPosterPaths: ["/a.jpg"])])
        let store = ListsStore(backend: backend, userID: userID)
        await store.load()

        await store.toggle(show: show, onList: list.id, at: Date(timeIntervalSince1970: 0))

        #expect(store.lists.first?.itemCount == 2)
        #expect(store.lists.first?.coverPosterPaths == ["/a.jpg"])
    }

    @Test func aMembershipReadCutShortSaysNothingWentWrong() async {
        let (store, backend) = makeStore()
        backend.failure = CancellationError()
        await store.loadMembership(showID: 1)
        #expect(store.errorMessage == nil)
    }
}
