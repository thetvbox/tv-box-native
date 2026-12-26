import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct ListDetailModelTests {
    private let me = DataFixtures.userID
    private let ada = DataFixtures.otherUserID
    private let list = DataFixtures.list(user: DataFixtures.userID, name: "Weekend")
    private let undo = UndoSlot()

    private func makeModel(
        backend: FakeListsBackend,
        listID: UUID? = nil,
        ownerID: UUID? = nil
    ) -> (ListDetailModel, ListsStore) {
        let lists = ListsStore(backend: backend, userID: me, undo: undo)
        let model = ListDetailModel(listID: listID ?? list.id, ownerID: ownerID ?? me, viewerID: me, backend: backend, viewerLists: lists)
        return (model, lists)
    }

    private func backend() -> FakeListsBackend {
        FakeListsBackend(
            lists: [ShowListSummary(list: list, itemCount: 2)],
            items: [
                DataFixtures.listItem(list: list.id, show: 1, name: "Andor"),
                DataFixtures.listItem(list: list.id, show: 2, name: "Lost")
            ]
        )
    }

    @Test func theOwnerSeesTheListAndItsShows() async {
        let (model, _) = makeModel(backend: backend())

        await model.load()

        #expect(model.phase == .loaded)
        #expect(model.list?.name == "Weekend")
        #expect(model.items.map(\.showName) == ["Andor", "Lost"])
        #expect(model.isOwner)
        #expect(!model.isMissing)
    }

    @Test func refreshingPicksUpShowsAddedElsewhereAndKeepsThemWhenAReadFails() async {
        let lists = backend()
        let (model, _) = makeModel(backend: lists)
        await model.load()

        lists.items.append(DataFixtures.listItem(list: list.id, show: 3, name: "Dark"))
        await model.refresh()
        #expect(model.items.count == 3)

        lists.failure = URLError(.notConnectedToInternet)
        await model.refresh()
        #expect(model.phase == .loaded)
        #expect(model.items.count == 3)
        #expect(model.loadError != nil, "the page says why it isn't up to date")
    }

    @Test func refreshingBeforeALoadLoads() async {
        let (model, _) = makeModel(backend: backend())

        await model.refresh()

        #expect(model.phase == .loaded)
        #expect(model.items.count == 2)
    }

    @Test func aListDeletedElsewhereGoesMissingOnRefresh() async {
        let lists = backend()
        let (model, _) = makeModel(backend: lists)
        await model.load()

        lists.lists = []
        await model.refresh()

        #expect(model.list == nil)
        #expect(model.isMissing)
    }

    @Test func aListThatIsNotThatMembersIsTreatedAsMissing() async {
        let (model, _) = makeModel(backend: backend(), ownerID: ada)
        await model.load()
        #expect(model.isMissing)
        #expect(!model.isOwner)

        let (gone, _) = makeModel(backend: backend(), listID: UUID())
        await gone.load()
        #expect(gone.isMissing)
    }

    @Test func someoneElsesListCannotBeChanged() async {
        let other = DataFixtures.list(user: ada, name: "Ada's")
        let lists = FakeListsBackend(
            lists: [ShowListSummary(list: other, itemCount: 1)], items: [DataFixtures.listItem(list: other.id, show: 1)]
        )
        let (model, _) = makeModel(backend: lists, listID: other.id, ownerID: ada)
        await model.load()

        await model.remove(model.items[0])
        await model.reorder([1])
        let deleted = await model.delete()

        #expect(model.items.count == 1)
        #expect(!deleted)
        #expect(lists.removedShows.isEmpty)
        #expect(lists.deletedLists.isEmpty)
        #expect(lists.reorders.isEmpty)
    }

    @Test func removingAShowOffersAnUndoAndTheProfileListFollows() async {
        let lists = backend()
        let (model, store) = makeModel(backend: lists)
        await store.load()
        await model.load()

        await model.remove(model.items[0])

        #expect(model.items.map(\.showName) == ["Lost"])
        #expect(undo.current?.message == "Removed Andor from Weekend")
        #expect(store.lists.first?.itemCount == 1)
        await undo.perform()
        #expect(model.items.count == 2)
    }

    @Test func theOwnerReordersTheShowsAndHearsWhenSavingFails() async {
        let lists = backend()
        let (model, _) = makeModel(backend: lists)
        await model.load()

        await model.reorder([2, 1])
        #expect(model.items.map(\.showName) == ["Lost", "Andor"])
        lists.failure = TestError()
        await model.reorder([1, 2])
        #expect(model.saveError != nil)
        #expect(model.items.map(\.showName) == ["Lost", "Andor"])
    }

    @Test func aFailedRemovalSaysWhy() async {
        let lists = backend()
        let (model, _) = makeModel(backend: lists)
        await model.load()
        lists.failure = TestError()

        await model.remove(model.items[0])

        #expect(model.saveError != nil)
        #expect(model.items.count == 2)
        model.dismissSaveError()
        #expect(model.saveError == nil)
    }

    @Test func deletingTheListRemovesItFromTheProfile() async {
        let lists = backend()
        let (model, store) = makeModel(backend: lists)
        await model.load()

        #expect(await model.delete())

        #expect(lists.deletedLists == [list.id])
        #expect(store.lists.isEmpty)
    }

    @Test func aFailedDeletionKeepsTheList() async {
        let lists = backend()
        let (model, store) = makeModel(backend: lists)
        await store.load()
        await model.load()
        lists.failure = TestError()

        #expect(await !model.delete())

        #expect(model.saveError != nil)
        #expect(store.lists.count == 1)
    }

    @Test func aFailedReadOfTheListOrItsShowsCanBeTriedAgain() async {
        let lists = backend()
        lists.itemsFailure = TestError()
        let (model, _) = makeModel(backend: lists)
        await model.load()
        #expect(model.phase == .failed)
        #expect(model.loadError != nil)

        lists.itemsFailure = nil
        lists.failure = TestError()
        await model.load()
        #expect(model.phase == .failed)

        lists.failure = nil
        await model.load()
        #expect(model.phase == .loaded)
    }

    @Test func aReadCutShortIsReadAgainNextTimeAndLeavesALoadedListAlone() async {
        let lists = backend()
        lists.failure = CancellationError()
        let (model, _) = makeModel(backend: lists)
        await model.load()
        #expect(model.phase == .idle)

        lists.failure = nil
        await model.load()
        lists.failure = CancellationError()
        await model.refresh()

        #expect(model.phase == .loaded)
        #expect(model.loadError == nil)
    }
}
