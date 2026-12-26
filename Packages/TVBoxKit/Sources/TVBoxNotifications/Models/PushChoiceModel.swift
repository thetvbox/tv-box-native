import Foundation
import Observation
import TVBoxData

/// A notification switch in Settings, such as Weekly Friends Recap: read once, flipped at once, and flipped back if saving fails.
@MainActor
@Observable
public final class PushChoiceModel {
    public private(set) var isOn = true
    public private(set) var errorMessage: String?
    private let backend: any PushChoiceBackend
    /// Counts flips made here, so a read that overlapped one doesn't flip the switch back.
    @ObservationIgnored private var flips = 0

    public init(backend: any PushChoiceBackend) {
        self.backend = backend
    }

    /// Reads the member's choice; a failed read leaves the switch as it was.
    public func load(userID: UUID) async {
        let before = flips
        guard let read = try? await backend.isOn(userID: userID), flips == before else { return }
        isOn = read
    }

    public func set(_ on: Bool, userID: UUID) async {
        let previous = isOn
        flips += 1
        let mine = flips
        isOn = on
        errorMessage = nil
        do {
            try await backend.set(on: on, userID: userID)
        } catch {
            if flips == mine { isOn = previous }
            errorMessage = DataError.message(for: error)
        }
    }

    public func dismissError() {
        errorMessage = nil
    }
}
