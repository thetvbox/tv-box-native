import FoundationModels
import TVBoxShowDetail

/// Writes with Apple Intelligence's on-device model, so episode summaries never leave the phone.
@available(iOS 26, *)
nonisolated struct OnDeviceCatchUpWriter: CatchUpWriter {
    var isAvailable: Bool {
        SystemLanguageModel.default.isAvailable
    }

    func write(prompt: String, instructions: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { continuation in
            let task = Task {
                do {
                    let session = LanguageModelSession(instructions: instructions)
                    for try await draft in session.streamResponse(to: prompt) {
                        continuation.yield(draft.content)
                    }
                    continuation.finish()
                } catch {
                    continuation.finish(throwing: error)
                }
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }
}
