/// A store whose rows come from one read, with its phase and why the last read or save failed.
@MainActor
protocol ReadingStore: AnyObject {
    var phase: LoadPhase { get set }
    var errorMessage: String? { get set }
}

extension ReadingStore {
    /// What an undo hands back: nothing once it worked, or why the store says it didn't.
    func reversal(_ succeeded: Bool) -> String? {
        succeeded ? nil : errorMessage ?? DataError.unknownFailure
    }

    /// Runs a read from loading to loaded, or to failed keeping why; a cancelled read goes back to where things stood.
    func read(_ apply: () async throws -> Void) async {
        let before = phase
        phase = .loading
        errorMessage = nil
        do {
            try await apply()
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            phase.cancelRead(startedFrom: before)
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }
}
