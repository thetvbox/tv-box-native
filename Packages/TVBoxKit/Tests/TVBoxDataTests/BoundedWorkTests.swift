import Foundation
import Synchronization
import Testing
@testable import TVBoxData

struct BoundedWorkTests {
    @Test func noMoreThanTheWidthRunAtOnceAndEveryAnswerIsKept() async {
        let running = Mutex(0)
        let busiest = Mutex(0)

        let doubled = await boundedResults(for: Array(1...7), width: 2) { number -> Int? in
            let now = running.withLock { count -> Int in
                count += 1
                return count
            }
            busiest.withLock { $0 = max($0, now) }
            await Task.yield()
            running.withLock { $0 -= 1 }
            return number == 4 ? nil : number * 2
        }

        #expect(busiest.withLock { $0 } <= 2)
        #expect(doubled.count == 6)
        #expect(doubled[7] == 14)
        #expect(doubled[4] == nil)
    }
}

@MainActor
struct ReadingStoreTests {
    private final class Store: ReadingStore {
        var phase: LoadPhase = .idle
        var errorMessage: String?
    }

    @Test func anUndoThatFailedWithoutAReasonStillSaysSomething() {
        let store = Store()

        #expect(store.reversal(true) == nil)
        #expect(store.reversal(false) == DataError.unknownFailure)
        store.errorMessage = "Offline"
        #expect(store.reversal(false) == "Offline")
    }
}
