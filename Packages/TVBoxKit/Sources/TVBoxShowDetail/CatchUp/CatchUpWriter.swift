import Foundation

/// Writes text from a prompt and instructions, a growing draft at a time; the app's is Apple Intelligence on the device.
public protocol CatchUpWriter: Sendable {
    /// False on devices without Apple Intelligence, or while it's turned off or still downloading.
    var isAvailable: Bool { get }

    /// Each element is the whole draft so far.
    func write(prompt: String, instructions: String) -> AsyncThrowingStream<String, any Error>
}

/// Where there's no model to write with, Catch Me Up doesn't appear.
public nonisolated struct NoCatchUpWriter: CatchUpWriter {
    public init() {}

    public var isAvailable: Bool { false }

    public func write(prompt: String, instructions: String) -> AsyncThrowingStream<String, any Error> {
        AsyncThrowingStream { $0.finish() }
    }
}
