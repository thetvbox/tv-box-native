import Foundation
import Observation

/// A reversal that hands back why it failed, or nil once it worked.
public typealias UndoReversal = () async -> String?

/// One reversible change that was just made, offered to the person for a few seconds, or word that undoing one failed.
public struct UndoAction: Identifiable {
    public let id: UUID
    public let message: String
    /// Nil for the note that an undo didn't go through, which has nothing left to undo.
    fileprivate let reverse: UndoReversal?

    fileprivate init(id: UUID = UUID(), message: String, reverse: UndoReversal?) {
        self.id = id
        self.message = message
        self.reverse = reverse
    }

    public var canUndo: Bool { reverse != nil }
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

    /// Replaces any earlier offer with this one, whose reversal says why in its place when it fails.
    public func offer(_ message: String, reverse: @escaping UndoReversal) {
        show(UndoAction(message: message, reverse: reverse))
    }

    private func show(_ action: UndoAction) {
        current = action
        expiry?.cancel()
        let wait = allowsMoreTime ? longerWindow : window
        expiry = Task { [sleep] in
            do { try await sleep(wait) } catch { return }
            if current?.id == action.id { current = nil }
        }
    }

    /// Adds to what undoing the offer `id` puts back, as long as that offer is still the one shown.
    public func extend(_ id: UUID, reverse more: @escaping UndoReversal) {
        guard let action = current, action.id == id, let first = action.reverse else { return }
        current = UndoAction(id: id, message: action.message) {
            let failure = await first()
            let later = await more()
            return failure ?? later
        }
    }

    /// Reverses the offered change, if it is still offered; when that fails, says why for the same few seconds.
    public func perform() async {
        guard let reverse = current?.reverse else { return }
        dismiss()
        guard let failure = await reverse() else { return }
        show(UndoAction(message: String(localized: "Couldn't undo. \(failure)", bundle: .module), reverse: nil))
    }

    public func dismiss() {
        expiry?.cancel()
        expiry = nil
        current = nil
    }
}
