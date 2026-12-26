import Testing
@testable import TVBoxData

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
