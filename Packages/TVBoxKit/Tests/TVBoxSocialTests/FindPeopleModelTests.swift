import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct FindPeopleModelTests {
    private let backend = FakeMembersBackend()
    private let ada = DataFixtures.member(username: "ada")

    private func makeModel(pause: Duration = .zero) -> FindPeopleModel {
        backend.strangers = [ada, DataFixtures.member(username: "ben")]
        return FindPeopleModel(backend: backend, pause: pause)
    }

    @Test func typingFindsPeopleAndClearingEmptiesThePage() async {
        let model = makeModel()

        await model.search(" @ada ")
        #expect(model.results == [ada])
        #expect(model.phase == .loaded)
        #expect(backend.queries == ["ada"])

        await model.search("")
        #expect(model.results.isEmpty)
        #expect(model.phase == .idle)
    }

    @Test func oneLetterSearchesForNobody() async {
        let model = makeModel()
        await model.search("@a")
        #expect(backend.queries.isEmpty)
        #expect(FindPeopleModel.searchable("@a") == nil)
        #expect(FindPeopleModel.searchable("@ad") == "ad")
    }

    @Test func aFailureSaysWhyAndSearchingAgainClearsIt() async {
        let model = makeModel()
        backend.failure = TestError()
        await model.search("ada")
        #expect(model.phase == .failed)
        #expect(model.errorMessage != nil)

        backend.failure = nil
        await model.search("ada")
        #expect(model.errorMessage == nil)
        #expect(model.results == [ada])
    }

    @Test func aSearchTheNextLetterReplacesNeverLands() async {
        let gate = AsyncGate()
        backend.gate = gate
        let model = makeModel()
        let searching = Task { await model.search("ada") }
        await gate.arrival()
        searching.cancel()
        await gate.open()
        await searching.value

        #expect(model.results.isEmpty)
    }

    @Test func typingOnCutsThePauseShort() async {
        let model = makeModel(pause: .seconds(60))
        let searching = Task { await model.search("ada") }
        await Task.yield()
        searching.cancel()
        await searching.value
        #expect(backend.queries.isEmpty)
        #expect(model.phase == .idle)
    }
}
