import Foundation
import Observation
import TVBoxData

/// Settings' privacy choices, shown as chosen at once and put back if they don't save.
@MainActor
@Observable
public final class PrivacyModel {
    public private(set) var privacy = MemberPrivacy()
    public private(set) var phase: LoadPhase = .idle
    public private(set) var errorMessage: String?

    @ObservationIgnored private let backend: any PrivacyBackend
    @ObservationIgnored private let userID: UUID

    public init(backend: any PrivacyBackend, userID: UUID) {
        self.backend = backend
        self.userID = userID
    }

    public func load() async {
        guard phase.needsLoad else { return }
        phase = .loading
        errorMessage = nil
        do {
            privacy = try await backend.fetch(userID: userID)
            phase = .loaded
        } catch where DataError.isCancellation(error) {
            phase = .idle
        } catch {
            errorMessage = DataError.message(for: error)
            phase = .failed
        }
    }

    public func change(_ edit: (inout MemberPrivacy) -> Void) async {
        let before = privacy
        edit(&privacy)
        guard privacy != before else { return }
        errorMessage = nil
        do {
            try await backend.save(privacy, userID: userID)
        } catch {
            privacy = before
            errorMessage = DataError.message(for: error)
        }
    }

    public func dismissError() {
        errorMessage = nil
    }
}
