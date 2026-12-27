import Foundation
import Testing
import TVBoxCore
import TVBoxData
import TVBoxTestSupport

@MainActor
struct AccountGateTests {
    private let gate = AccountGate()
    private let show = ShowRef(id: 1, name: "Severance", posterPath: nil)

    @Test func leavingWaitsForTheSheetsOverThePageToClose() async {
        let (page, sheet) = (UUID(), UUID())
        gate.opened(page)
        gate.opened(sheet)
        gate.ask(.start, for: show)
        gate.sheetAppeared()
        #expect(gate.asks(over: sheet), "the sheet it puts up isn't a page of its own")
        let leaving = Task { await gate.leave() }
        #expect(await eventually { gate.isLeaving })
        #expect(!gate.isAsking)
        gate.closed(sheet)
        gate.sheetDisappeared()
        await leaving.value
        #expect(gate.isLeaving, "the page fading away takes no more taps")
        #expect(gate.request != nil)
        gate.returned()
        #expect(!gate.isLeaving)
    }

    @Test func whatWasTappedIsHandedOverOnceAndOnlyToItsShow() async {
        gate.ask(.start, for: show)
        #expect(gate.isAsking)
        await gate.leave()
        #expect(!gate.isAsking)
        #expect(gate.take(for: 2) == nil)
        #expect(gate.take(for: 1) == .start)
        #expect(gate.take(for: 1) == nil)
    }

    @Test func closingTheSheetForgetsIt() {
        gate.ask(.save, for: show)
        gate.cancel()
        #expect(!gate.isAsking)
        #expect(gate.request == nil)
    }

    @Test func askingForItsOwnSakeHoldsNothing() {
        gate.ask(.save, for: show)
        gate.ask()
        #expect(gate.isAsking)
        #expect(gate.request == nil)
    }

    @Test func theSheetGoesOverThePageOnTop() {
        let (page, sheet) = (UUID(), UUID())
        gate.opened(page)
        #expect(!gate.asks(over: page))
        gate.ask()
        #expect(gate.asks(over: page))
        gate.opened(sheet)
        #expect(!gate.asks(over: page))
        #expect(gate.asks(over: sheet))
        gate.closed(sheet)
        #expect(gate.asks(over: page))
    }

    @Test func aVisitorsLibraryAsksBeforeStartingOrSaving() async {
        let library = UserLibrary(userID: AppUser.visitor.id, backends: .visitor, gate: gate)
        #expect(library.isVisitors)
        #expect(await !library.startWatching(show))
        #expect(gate.request?.action == .start)
        #expect(await !library.saveForLater(show))
        #expect(gate.request?.action == .save)
        #expect(library.shelfError == nil)
        #expect(library.started.rows.isEmpty)
    }

    @Test func aMembersLibraryNeverAsks() async {
        let library = UserLibrary(userID: AppUser.sample().id, backends: .fakes(), gate: gate)
        #expect(!library.isVisitors)
        #expect(await library.startWatching(show))
        #expect(!gate.isAsking)
    }
}
