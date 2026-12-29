import Foundation
import Observation

/// Settings' Delete Account, which deletes it everywhere.
@MainActor
@Observable
public final class AccountSettingsModel {
    public private(set) var isDeleting = false
    public private(set) var errorMessage: String?

    private let backend: AccountSettingsBackend
    private let onDeleted: @MainActor () async -> Void

    public init(backend: AccountSettingsBackend, onDeleted: @escaping @MainActor () async -> Void) {
        self.backend = backend
        self.onDeleted = onDeleted
    }

    /// Deletes the account on the server, then signs out here; a failure leaves everything as it was.
    public func deleteAccount() async {
        guard !isDeleting else { return }
        isDeleting = true
        errorMessage = nil
        do {
            try await backend.deleteAccount()
            await onDeleted()
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
        }
        isDeleting = false
    }

    public func dismissError() {
        errorMessage = nil
    }
}
