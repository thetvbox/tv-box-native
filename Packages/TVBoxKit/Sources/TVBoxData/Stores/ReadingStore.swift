/// A store whose rows come from one read, with its phase and why the last read or save failed.
@MainActor
protocol ReadingStore: AnyObject {
    var phase: LoadPhase { get set }
    var errorMessage: String? { get set }
}

extension ReadingStore {
    /// Runs a read from loading to loaded, or to failed keeping why.
    func read(_ apply: () async throws -> Void) async {
        phase = .loading
        errorMessage = nil
        do {
            try await apply()
            phase = .loaded
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }
}
