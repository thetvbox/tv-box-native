import Foundation
import Observation
import TVBoxData

/// The Weekly Friends Recap switch in Settings: read once, flipped at once, and flipped back if saving fails.
@MainActor
@Observable
public final class WeeklyDigestModel {
    public private(set) var isOn = true
    public private(set) var errorMessage: String?
    private let backend: any WeeklyDigestBackend

    public init(backend: any WeeklyDigestBackend) {
        self.backend = backend
    }

    /// Reads the member's choice; a failed read leaves the switch as it was.
    public func load(userID: UUID) async {
        if let read = try? await backend.isOn(userID: userID) { isOn = read }
    }

    public func set(_ on: Bool, userID: UUID) async {
        let previous = isOn
        isOn = on
        errorMessage = nil
        do {
            try await backend.set(on: on, userID: userID)
        } catch {
            isOn = previous
            errorMessage = DataError.message(for: error)
        }
    }

    public func dismissError() {
        errorMessage = nil
    }
}
