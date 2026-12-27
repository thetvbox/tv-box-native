import Foundation
import Testing
import TVBoxCore
import TVBoxData
import TVBoxSearch
import TVBoxTestSupport

@MainActor
struct PickShowsModelTests {
    private let tmdb = FakeTmdbService()
    private let started = FakeShowRowBackend<ShowStarted>()
    private let library: UserLibrary
    private let severance = TmdbFixtures.showSummary(1, "Severance")
    private let andor = TmdbFixtures.showSummary(2, "Andor")
    private let bear = TmdbFixtures.showSummary(3, "The Bear")

    init() {
        library = UserLibrary(userID: AppUser.sample().id, backends: .fakes(started: started))
        tmdb.configure { $0.shows = [TmdbFixtures.showSummary(3, "The Bear")] }
    }

    private func model(cameFor: ShowRef? = nil) -> PickShowsModel {
        PickShowsModel(tmdb: tmdb, library: library, cameFor: cameFor, pause: .zero)
    }

    @Test func theShowSomeoneCameForIsPickedAndLeadsWhenItsNotPopular() {
        let model = model(cameFor: bear.ref)
        #expect(model.isPicked(3))
        #expect(model.shows(besides: [severance, andor]).map(\.id) == [3, 1, 2])
        #expect(model.shows(besides: [severance, bear]).map(\.id) == [1, 3])
        model.toggle(bear)
        #expect(model.picked.isEmpty)
        #expect(model.shows(besides: [severance]).map(\.id) == [3, 1], "putting it back doesn't take it off the page")
    }

    @Test func aShowFoundBySearchingStaysPickedOnceTheSearchIsCleared() async {
        let model = model()
        model.toggle(severance)
        await model.search(" bear ")
        #expect(model.phase == .loaded)
        #expect(model.searchedQuery == "bear")
        #expect(model.shows(besides: [severance]).map(\.id) == [3])
        model.toggle(bear)
        await model.search("")
        #expect(model.picked.map(\.id) == [1, 3])
        #expect(model.shows(besides: [severance, andor]).map(\.id) == [3, 1, 2])
    }

    @Test func aSearchThatFailsSaysWhyAndCanRunAgain() async {
        let model = model()
        tmdb.configure { $0.failure = .invalidResponse }
        await model.search("bear")
        #expect(model.phase == .failed)
        #expect(model.searchError == DataError.invalidResponse.errorDescription)

        tmdb.configure { $0.failure = nil }
        await model.search("bear")
        #expect(model.phase == .loaded)
        await model.search("bear")
        #expect(model.phase == .loaded)
    }

    @Test func aSearchReplacedByTheNextLetterLandsNowhere() async {
        let model = PickShowsModel(tmdb: tmdb, library: library)
        let search = Task { await model.search("bear") }
        search.cancel()
        await search.value
        #expect(model.searchedQuery.isEmpty)
        #expect(model.phase == .idle)
    }

    @Test func savingStartsThemAllInOrderWithOneUndo() async {
        let model = model()
        for show in [severance, andor, bear] { model.toggle(show) }
        #expect(await model.save())
        #expect(!model.isSaving)
        #expect(library.started.rows.sorted { $0.startedAt > $1.startedAt }.map(\.showID) == [1, 2, 3])
        #expect(library.undo.current?.message == "Added 3 shows to Continue Watching")

        await library.undo.perform()
        #expect(library.started.rows.isEmpty)
    }

    @Test func oneShowIsStartedLikeAnyOther() async {
        let model = model(cameFor: severance.ref)
        #expect(await model.save())
        #expect(library.undo.current?.message == "Added Severance to Continue Watching")
    }

    @Test func whateverDoesntSaveStaysPickedAndIsNamed() async {
        started.failure = TestError()
        let one = model(cameFor: severance.ref)
        #expect(await !one.save())
        #expect(one.saveError == "Couldn't add Severance. Try again.")

        let two = model(cameFor: severance.ref)
        two.toggle(andor)
        #expect(await !two.save())
        #expect(two.picked.map(\.id) == [1, 2])
        #expect(two.saveError == "Couldn't add Severance and Andor. Try again.")
        #expect(library.undo.current == nil)
        #expect(library.shelfError == nil)
        two.toggle(andor)
        #expect(two.saveError == nil)

        started.failure = nil
        #expect(await two.save())
    }

    @Test func undoingSaysWhyWhenItCant() async {
        let model = model(cameFor: severance.ref)
        model.toggle(andor)
        #expect(await model.save())
        started.failure = TestError()
        await library.undo.perform()
        #expect(library.undo.current?.canUndo == false)
    }
}
