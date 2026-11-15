import TVBoxShowDetail

/// A retelling that arrives in a few drafts, so UI tests see Catch Me Up write without a model on the simulator.
nonisolated struct OfflineCatchUpWriter: CatchUpWriter {
    var isAvailable: Bool { true }

    func write(prompt: String, instructions: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            for draft in OfflineConstants.catchUpDrafts { continuation.yield(draft) }
            continuation.finish()
        }
    }
}
