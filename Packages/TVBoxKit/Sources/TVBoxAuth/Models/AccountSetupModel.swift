import Foundation
import Observation
import TVBoxCore
import TVBoxOnboarding

/// Drives the one setup screen a new sign-in gets: a username and a birthday, or linking an existing account instead.
@MainActor
@Observable
public final class AccountSetupModel {
    public var username = ""
    public private(set) var birthday: Date
    public private(set) var hasPickedBirthday = false
    public private(set) var login: SignedInLogin?
    public private(set) var errorMessage: String?
    public private(set) var isBusy = false

    private let check: UsernameCheck
    private let backend: AccountBackend
    private let onCreated: () -> Void
    private let onCompleted: () async -> Void

    init(
        backend: AccountBackend,
        debounce: Duration = AuthConstants.usernameCheckDebounce,
        now: Date = .now,
        digit: @escaping () -> Int = UsernameIdeas.randomDigit,
        onCreated: @escaping () -> Void = {},
        onCompleted: @escaping () async -> Void
    ) {
        self.backend = backend
        check = UsernameCheck(backend: backend, debounce: debounce, digit: digit)
        self.onCreated = onCreated
        self.onCompleted = onCompleted
        birthday = now.addingTimeInterval(-OnboardingConstants.defaultBirthdayOffset)
    }

    public var availability: UsernameAvailability { check.availability }

    /// A free username like the taken one just typed.
    public var alternative: String? { check.alternative }

    /// The name the sign-in shared, which the new profile goes by until it's changed in Settings.
    public var sharedName: ProfileNames {
        ProfileNames(first: login?.firstName, last: login?.lastName)
    }

    /// Learns which sign-in this is, then fills in a free username from the name it shared unless one's been typed.
    public func loadLogin() async {
        login = await backend.signedInLogin()
        guard username.isEmpty, let name = sharedName.first, let free = await check.freeUsername(like: name),
              username.isEmpty else { return }
        take(free)
    }

    /// Puts the free username offered for a taken one in the field.
    public func takeAlternative() {
        if let alternative { take(alternative) }
    }

    public func pickBirthday(_ date: Date) {
        birthday = date
        hasPickedBirthday = true
        errorMessage = nil
    }

    /// Checks username availability after a debounce, finding a free one like it when it's taken.
    public func checkAvailability() async {
        errorMessage = nil
        do {
            try await check.check(username)
        } catch {
            errorMessage = AuthErrorMessage.message(for: error)
        }
    }

    /// Creates the account, or says what's still needed. A username not checked yet is left to the database, which has the last word.
    public func createAccount() async {
        guard !isBusy else { return }
        if let problem {
            errorMessage = problem.errorDescription
            return
        }
        let created = await perform {
            do {
                try await create(named: sharedName)
                return true
            } catch AuthBackendError.usernameTaken {
                check.markTaken()
                throw AuthBackendError.usernameTaken
            }
        }
        guard created else { return }
        onCreated()
        await onCompleted()
    }

    /// A real name can read as a word the database refuses, so the account is then made without it.
    private func create(named names: ProfileNames) async throws {
        do {
            try await backend.createAccount(NewAccount(username: username, names: names, birthday: birthday))
        } catch where SupabaseSchema.isObjectionable(error) && names != .none {
            try await create(named: .none)
        }
    }

    /// What stops the account being created, the first thing on the page first.
    private var problem: (any LocalizedError)? {
        if !AuthConstants.isValidUsername(username) { return AuthBackendError.invalidUsername }
        if availability == .taken { return AuthBackendError.usernameTaken }
        return BirthdayRules.problem(with: birthday, isPicked: hasPickedBirthday)
    }

    private func take(_ free: String) {
        check.remember(free: free)
        username = free
    }

    /// Returns whether the code was sent.
    @discardableResult
    public func sendLinkCode(email: String) async -> Bool {
        guard email != login?.email else {
            errorMessage = AuthBackendError.alreadySignedInWithEmail.errorDescription
            return false
        }
        return await perform {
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
