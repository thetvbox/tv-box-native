import Foundation
import Observation
import TVBoxOnboarding

/// Drives the one setup screen a new sign-in gets: a username, a name, and a birthday, or linking an existing account instead.
@MainActor
@Observable
public final class AccountSetupModel {
    public var username = ""
    public var firstName = ""
    public var lastName = ""
    public var displayName = ""
    public private(set) var birthday: Date
    public private(set) var hasPickedBirthday = false
    public private(set) var login: SignedInLogin?
    public private(set) var availability: UsernameAvailability = .idle
    public private(set) var errorMessage: String?
    public private(set) var isBusy = false

    private let backend: AccountBackend
    private let debounce: Duration
    private let onCompleted: () async -> Void

    public init(
        backend: AccountBackend,
        debounce: Duration = AuthConstants.usernameCheckDebounce,
        now: Date = .now,
        onCompleted: @escaping () async -> Void
    ) {
        self.backend = backend
        self.debounce = debounce
        self.onCompleted = onCompleted
        birthday = now.addingTimeInterval(-OnboardingConstants.defaultBirthdayOffset)
    }

    /// The username free and a name given; a birthday not yet picked is pointed out on Create, since its row already shows a date.
    public var canCreate: Bool {
        availability == .available && !trimmed(firstName).isEmpty && !trimmed(lastName).isEmpty && !isBusy
    }

    /// Learns which sign-in this is, filling in a name Apple shared when nothing's been typed yet.
    public func loadLogin() async {
        login = await backend.signedInLogin()
        if firstName.isEmpty { firstName = login?.firstName ?? "" }
        if lastName.isEmpty { lastName = login?.lastName ?? "" }
    }

    public func pickBirthday(_ date: Date) {
        birthday = date
        hasPickedBirthday = true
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
        guard hasPickedBirthday else {
            errorMessage = String(localized: "Pick your birthday, so we can confirm you're old enough for TV Box.", bundle: .module)
            return
        }
        guard BirthdayRules.isOldEnough(birthday) else {
            errorMessage = OnboardingError.underMinimumAge.errorDescription
            return
        }
        let created = await perform {
            do {
                try await backend.createAccount(newAccount)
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

    private var newAccount: NewAccount {
        let display = trimmed(displayName, limit: OnboardingConstants.maxDisplayNameLength)
        return NewAccount(
            username: username,
            firstName: trimmed(firstName, limit: OnboardingConstants.maxNameLength),
            lastName: trimmed(lastName, limit: OnboardingConstants.maxNameLength),
            displayName: display.isEmpty ? nil : display,
            birthday: birthday
        )
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Trimmed and cut off at the limit, so a stored name never exceeds it.
    private func trimmed(_ value: String, limit: Int) -> String {
        trimmed(String(trimmed(value).prefix(limit)))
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
