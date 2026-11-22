import Foundation
import Synchronization
import Testing
import TVBoxData
import TVBoxTestSupport

@MainActor
struct UndoSlotTests {
    private final class SleepScript: Sendable {
        let gates = [AsyncGate(), AsyncGate()]
        private let calls = Mutex(0)

        var sleeper: UndoSlot.Sleeper {
            { [self] _ in
                let index = calls.withLock { value -> Int in
                    defer { value += 1 }
                    return min(value, gates.count - 1)
                }
                await gates[index].wait()
            }
        }
    }

    @Test func offeringShowsTheMessage() {
        let slot = UndoSlot()
        slot.offer("Removed") { nil }
        #expect(slot.current?.message == "Removed")
    }

    @Test func anUndoThatFailsSaysWhyAndCannotBeUndoneAgain() async {
        let slot = UndoSlot()
        slot.offer("Removed", reverse: { "You appear to be offline. Try again." })

        await slot.perform()

        #expect(slot.current?.canUndo == false)
        #expect(slot.current?.message.contains("You appear to be offline") == true)
        await slot.perform()
        #expect(slot.current?.canUndo == false)
    }

    @Test func anUndoThatWorksLeavesNothingBehind() async {
        let slot = UndoSlot()
        slot.offer("Removed", reverse: { nil })

        await slot.perform()

        #expect(slot.current == nil)
    }

    @Test func anExtendedUndoReportsTheFirstFailure() async {
        let slot = UndoSlot()
        slot.offer("Marked", reverse: { nil })
        let offer = try? #require(slot.current?.id)
        slot.extend(offer ?? UUID(), reverse: { "Watchlist failed" })

        await slot.perform()

        #expect(slot.current?.message.contains("Watchlist failed") == true)
    }

    @Test func theOfferExpiresAfterTheWindow() async {
        let script = SleepScript()
        let slot = UndoSlot(sleep: script.sleeper)
        slot.offer("Removed") { nil }

        await script.gates[0].open()
        #expect(await eventually { slot.current == nil })
    }

    @Test func aNewerOfferSurvivesTheEarlierOffersExpiry() async {
        let script = SleepScript()
        let slot = UndoSlot(sleep: script.sleeper)
        slot.offer("First") { nil }
        slot.offer("Second") { nil }

        await script.gates[0].open()
        for _ in 0..<50 { await Task.yield() }
        #expect(slot.current?.message == "Second")

        await script.gates[1].open()
        #expect(await eventually { slot.current == nil })
    }

    @Test func aCancelledWaitLeavesTheOfferAlone() async {
        let slot = UndoSlot(sleep: { _ in throw CancellationError() })
        slot.offer("Removed") { nil }
        for _ in 0..<50 { await Task.yield() }
        #expect(slot.current?.message == "Removed")
    }

    @Test func performingRunsTheReversalOnceAndClearsTheOffer() async {
        let slot = UndoSlot()
        let ran = Mutex(0)
        slot.offer("Removed") { ran.withLock { $0 += 1 }; return nil }

        await slot.perform()
        await slot.perform()

        #expect(ran.withLock { $0 } == 1)
        #expect(slot.current == nil)
    }

    @Test func performingWithNothingOfferedDoesNothing() async {
        let slot = UndoSlot()
        await slot.perform()
        #expect(slot.current == nil)
    }

    @Test func dismissingClearsTheOfferWithoutReversing() async {
        let slot = UndoSlot()
        let ran = Mutex(false)
        slot.offer("Removed") { ran.withLock { $0 = true }; return nil }

        slot.dismiss()

        #expect(slot.current == nil)
        #expect(!ran.withLock { $0 })
    }

    @Test func eachOfferHasItsOwnIdentity() {
        let slot = UndoSlot()
        slot.offer("A") { nil }
        let first = slot.current?.id
        slot.offer("A") { nil }
        #expect(first != slot.current?.id)
    }

    @Test func extendingAnOfferUndoesBothPartsAndLeavesOtherOffersAlone() async throws {
        let slot = UndoSlot()
        var undone: [String] = []
        slot.offer("Marked") { undone.append("mark"); return nil }
        let offer = try #require(slot.current?.id)

        slot.extend(UUID()) { undone.append("stranger"); return nil }
        slot.extend(offer) { undone.append("watchlist"); return nil }
        #expect(slot.current?.id == offer)
        #expect(slot.current?.message == "Marked")
        await slot.perform()

        #expect(undone == ["mark", "watchlist"])
    }

    @Test func moreTimeKeepsTheOfferUpLonger() async throws {
        let waits = Mutex<[Duration]>([])
        let slot = UndoSlot(window: .seconds(8), longerWindow: .seconds(20)) { duration in
            waits.withLock { $0.append(duration) }
        }
        slot.offer("Short") { nil }
        slot.allowsMoreTime = true
        slot.offer("Long") { nil }
        for _ in 0..<100 where waits.withLock({ $0.count }) < 2 { await Task.yield() }

        #expect(waits.withLock { $0 } == [.seconds(8), .seconds(20)])
    }
}
