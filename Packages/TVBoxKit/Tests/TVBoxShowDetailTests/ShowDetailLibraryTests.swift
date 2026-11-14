import Foundation
import Testing
import TVBoxData
import TVBoxShowDetail
import TVBoxTestSupport

@MainActor
struct ShowDetailLibraryTests {
    @Test func rewatchesAreLoggedAndDeletedWithUndos() async throws {
        let harness = ShowDetailHarness()
        harness.rewatches.rewatches = [DataFixtures.rewatch(user: harness.user.id, show: 99)]
        let model = await harness.loadedModel()

        await model.logRewatch(on: ShowDetailHarness.today)
        #expect(model.rewatches.count == 1)
        #expect(harness.library.undo.current?.message == "Rewatch logged")

        let logged = try #require(model.rewatches.first)
        await model.deleteRewatch(logged.id)
        #expect(model.rewatches.isEmpty)
        #expect(harness.library.undo.current?.message == "Rewatch deleted")
    }

    @Test func aRewatchThatFailsToSaveSaysWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.rewatches.failure = TestError()

        await model.logRewatch(on: ShowDetailHarness.today)

        #expect(model.rewatches.isEmpty)
        #expect(model.errorMessage != nil)
    }

    @Test func listsToggleTheShowOnAndOffWithAnUndo() async throws {
        let harness = ShowDetailHarness()
        let favourites = ShowListSummary(list: DataFixtures.list(user: harness.user.id, name: "Favourites"), itemCount: 1)
        harness.lists.lists = [favourites]
        let model = await harness.loadedModel()

        await model.toggleList(favourites)
        #expect(model.isOnList(favourites.list.id))

        await model.toggleList(favourites)
        #expect(!model.isOnList(favourites.list.id))
        #expect(harness.library.undo.current?.message == "Removed from Favourites")
    }

    @Test func aNewListStartsWithTheShowOnItAndBlankNamesAreIgnored() async throws {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()

        await model.createList(named: "   ")
        #expect(model.lists.isEmpty)

        await model.createList(named: " Comfort shows ")
        let list = try #require(model.lists.first)
        #expect(list.list.name == "Comfort shows")
        #expect(model.isOnList(list.list.id))
    }

    @Test func aListThatFailsToCreateSaysWhy() async {
        let harness = ShowDetailHarness()
        let model = await harness.loadedModel()
        harness.lists.failure = TestError()

        await model.createList(named: "Comfort shows")

        #expect(model.lists.isEmpty)
        #expect(model.errorMessage != nil)
    }

    @Test func listsThatFailToLoadSaySoInsteadOfLookingEmptyAndLoadAgain() async {
        let harness = ShowDetailHarness()
        harness.lists.failure = TestError()

        let model = await harness.loadedModel()

        #expect(model.listsError != nil)

        harness.lists.failure = nil
        await model.loadLists()

        #expect(model.listsError == nil)
    }
}
