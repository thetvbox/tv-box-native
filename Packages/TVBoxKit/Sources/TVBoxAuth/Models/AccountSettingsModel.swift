import AuthenticationServices
import Foundation
import Observation

/// Settings' account actions: adding a passkey for this device, and deleting the account everywhere.
@MainActor
@Observable
public final class AccountSettingsModel {
    public private(set) var isAddingPasskey = false
    /// True once a passkey was saved, until Settings has said so.
    public private(set) var addedPasskey = false
    public private(set) var isDeleting = false
    public private(set) var errorMessage: String?

    private let backend: AccountSettingsBackend
    private let onDeleted: @MainActor () async -> Void

    public init(backend: AccountSettingsBackend, onDeleted: @escaping @MainActor () async -> Void) {
        self.backend = backend
        self.onDeleted = onDeleted
    }

    /// Asks the server for a challenge, has iOS make the passkey with `authorize`, and has the server keep it.
    public func addPasskey(authorize: (PasskeyRegistrationChallenge) async throws -> PasskeyRegistration) async {
        guard !isAddingPasskey else { return }
        isAddingPasskey = true
        errorMessage = nil
        defer { isAddingPasskey = false }
        do {
            let challenge = try await backend.beginPasskeyRegistration()
            let registration = try await authorize(challenge)
            try await backend.completePasskeyRegistration(registration)
            addedPasskey = true
        } catch let error as ASAuthorizationError where error.code == .canceled {
            return
        } catch let error as ASAuthorizationError where error.code == .matchedExcludedCredential {
            errorMessage = String(localized: "This device already has a passkey for TV Box.", bundle: .module)
        } catch is ASAuthorizationError {
            errorMessage = String(localized: "Couldn't add a passkey right now. Try again later.", bundle: .module)
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
        }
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

    public func dismissAddedPasskey() {
        addedPasskey = false
    }

    public func dismissError() {
        errorMessage = nil
    }
}
