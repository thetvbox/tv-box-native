import Foundation
import Observation

/// One reversible change that was just made, offered to the person for a few seconds.
public struct UndoAction: Identifiable {
    public let id: UUID
    public let message: String
    fileprivate let reverse: () async -> Void

    fileprivate init(id: UUID = UUID(), message: String, reverse: @escaping () async -> Void) {
        self.id = id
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
    /// Keeps each offer up longer, for VoiceOver users who need time to reach the button.
    public var allowsMoreTime = false

    private let window: Duration
    private let longerWindow: Duration
    private let sleep: Sleeper
    private var expiry: Task<Void, Never>?

    public init(
        window: Duration = .seconds(DataLimits.undoSeconds),
        longerWindow: Duration = .seconds(DataLimits.undoSecondsWithMoreTime),
        sleep: @escaping Sleeper = { try await Task.sleep(for: $0) }
    ) {
        self.window = window
        self.longerWindow = longerWindow
        self.sleep = sleep
    }

    /// Replaces any earlier offer with this one.
    public func offer(_ message: String, reverse: @escaping () async -> Void) {
        let action = UndoAction(message: message, reverse: reverse)
        current = action
        expiry?.cancel()
        let wait = allowsMoreTime ? longerWindow : window
        expiry = Task { [sleep] in
            do { try await sleep(wait) } catch { return }
            if current?.id == action.id { current = nil }
        }
    }

    /// Adds to what undoing the offer `id` puts back, as long as that offer is still the one shown.
    public func extend(_ id: UUID, reverse more: @escaping () async -> Void) {
        guard let action = current, action.id == id else { return }
        let first = action.reverse
        current = UndoAction(id: id, message: action.message) {
            await first()
            await more()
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
