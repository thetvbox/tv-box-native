import Foundation
import Observation

/// Drives the screen shown when a session exists but no account does: create one, or link an existing one.
@MainActor
@Observable
public final class AccountSetupModel {
    public var username = ""
    public var inviteCode = ""
    public private(set) var availability: UsernameAvailability = .idle
    public private(set) var errorMessage: String?
    public private(set) var isBusy = false

    private let backend: AccountBackend
    private let debounce: Duration
    private let onCompleted: () async -> Void

    public init(
        backend: AccountBackend,
        debounce: Duration = AuthConstants.usernameCheckDebounce,
        onCompleted: @escaping () async -> Void
    ) {
        self.backend = backend
        self.debounce = debounce
        self.onCompleted = onCompleted
    }

    public var canCreate: Bool {
        availability == .available && !trimmedInviteCode.isEmpty && !isBusy
    }

    private var trimmedInviteCode: String {
        inviteCode.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Checks username availability after a debounce.
    public func checkAvailability() async {
        errorMessage = nil
        guard !username.isEmpty else {
            availability = .idle
            return
        }
        guard AuthConstants.isValidUsername(username) else {
            availability = .invalid
            return
        }
        availability = .checking
        do {
            try await Task.sleep(for: debounce)
            let available = try await backend.isUsernameAvailable(username)
            availability = available ? .available : .taken
        } catch {
            guard !Task.isCancelled else { return }
            availability = .idle
            errorMessage = AuthErrorMessage.message(for: error)
        }
    }

    public func createAccount() async {
        guard canCreate else { return }
        let created = await perform {
            do {
                try await backend.createAccount(username: username, inviteCode: trimmedInviteCode)
                return true
            } catch AuthBackendError.usernameTaken {
                availability = .taken
                return false
            }
        }
        if created { await onCompleted() }
    }

    /// Returns whether the code was sent.
    @discardableResult
    public func sendLinkCode(email: String) async -> Bool {
        await perform {
            try await backend.sendLinkCode(email: email)
            return true
        }
    }

    public func linkAccount(email: String, code: String) async {
        let linked = await perform {
            try await backend.linkExistingAccount(email: email, code: code)
            return true
        }
        if linked { await onCompleted() }
    }

    /// Clears an error left by another form, so each one opens clean.
    public func dismissError() {
        errorMessage = nil
    }

    /// Runs a backend action while tracking busy state and errors.
    private func perform(_ action: () async throws -> Bool) async -> Bool {
        isBusy = true
        errorMessage = nil
        defer { isBusy = false }
        do {
            return try await action()
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
            return false
        }
    }
}
