import Foundation
import Observation

/// One reversible change that was just made, offered to the person for a few seconds.
public struct UndoAction: Identifiable {
    public let id: UUID
    public let message: String
    fileprivate let reverse: () async -> Void

    fileprivate init(message: String, reverse: @escaping () async -> Void) {
        id = UUID()
        self.message = message
        self.reverse = reverse
    }
}

/// Holds the latest undoable change and expires it after the undo window.
@MainActor
@Observable
public final class UndoSlot {
    public typealias Sleeper = @Sendable (Duration) async throws -> Void

    public private(set) var current: UndoAction?

    private let window: Duration
    private let sleep: Sleeper
    private var expiry: Task<Void, Never>?

    public init(
        window: Duration = .seconds(DataLimits.undoSeconds),
        sleep: @escaping Sleeper = { try await Task.sleep(for: $0) }
    ) {
        self.window = window
        self.sleep = sleep
    }

    /// Replaces any earlier offer with this one.
    public func offer(_ message: String, reverse: @escaping () async -> Void) {
        let action = UndoAction(message: message, reverse: reverse)
        current = action
        expiry?.cancel()
        expiry = Task { [window, sleep] in
            do { try await sleep(window) } catch { return }
            if current?.id == action.id { current = nil }
        }
    }

    /// Reverses the offered change, if it is still offered.
    public func perform() async {
        guard let action = current else { return }
        dismiss()
        await action.reverse()
    }

    public func dismiss() {
        expiry?.cancel()
        expiry = nil
        current = nil
    }
}
