import AuthenticationServices
import Foundation
import Observation
import TVBoxCore

/// Settings' Passkeys page: the member's passkeys and what else signs them in, with adding one and taking one away.
@MainActor
@Observable
public final class PasskeysModel {
    public private(set) var isLoaded = false
    public private(set) var passkeys: [Passkey] = []
    public private(set) var logins: [LinkedLogin] = []
    public private(set) var isAdding = false
    /// The passkey being taken away.
    public private(set) var removing: Passkey.ID?
    /// Counts the passkeys added here, for the tap felt with each.
    public private(set) var addedCount = 0
    public private(set) var loadError: String?
    public private(set) var errorMessage: String?

    private let backend: AccountSettingsBackend
    /// Tells the password app which passkeys still work, so it drops the one just taken away.
    private let onRemoved: @MainActor ([Data]) async -> Void

    init(backend: AccountSettingsBackend, onRemoved: @escaping @MainActor ([Data]) async -> Void) {
        self.backend = backend
        self.onRemoved = onRemoved
    }

    /// Whether the member can sign in with a passkey; nil until that's known.
    public var isOn: Bool? {
        isLoaded ? !passkeys.isEmpty : nil
    }

    public func load() async {
        loadError = nil
        do {
            async let passkeys = backend.fetchPasskeys()
            async let logins = backend.fetchLogins()
            (self.passkeys, self.logins) = try await (passkeys, logins)
            isLoaded = true
        } catch {
            // What was read before stays when reading it again fails.
            if !isLoaded { loadError = AuthErrorMessage.message(for: error) }
        }
    }

    /// Asks the server for a challenge, has iOS make the passkey with `authorize`, and has the server keep it.
    public func add(authorize: (PasskeyRegistrationChallenge) async throws -> PasskeyRegistration) async {
        guard !isAdding else { return }
        isAdding = true
        errorMessage = nil
        defer { isAdding = false }
        do {
            let challenge = try await backend.beginPasskeyRegistration()
            let registration = try await authorize(challenge)
            try await backend.completePasskeyRegistration(registration)
            addedCount += 1
            await load()
        } catch let error as ASAuthorizationError where error.code == .canceled {
            return
        } catch let error as ASAuthorizationError where error.code == .matchedExcludedCredential {
            errorMessage = String(localized: "You already have a passkey on this device, so you're all set.", bundle: .module)
        } catch is ASAuthorizationError {
            errorMessage = String(localized: "Couldn't add a passkey right now. Try again later.", bundle: .module)
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
        }
    }

    /// Stops a passkey from signing in; a failure leaves it in the list.
    public func remove(_ passkey: Passkey) async {
        guard removing == nil else { return }
        removing = passkey.id
        errorMessage = nil
        defer { removing = nil }
        do {
            try await backend.removePasskey(id: passkey.id)
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
            return
        }
        passkeys.removeAll { $0.id == passkey.id }
        await onRemoved(passkeys.compactMap { Data(base64URLEncoded: $0.credentialID) })
    }

    public func dismissError() {
        errorMessage = nil
    }
}
