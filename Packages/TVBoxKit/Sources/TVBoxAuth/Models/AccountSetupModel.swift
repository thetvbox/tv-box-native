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
    public private(set) var availability: UsernameAvailability = .idle
    /// A free username like the taken one just typed.
    public private(set) var alternative: String?
    public private(set) var errorMessage: String?
    public private(set) var isBusy = false

    /// The last username found free here, so putting it in the field needs no second check.
    @ObservationIgnored private var knownFree: String?
    private let backend: AccountBackend
    private let debounce: Duration
    private let digit: () -> Int
    private let onCreated: () -> Void
    private let onCompleted: () async -> Void

    init(
        backend: AccountBackend,
        debounce: Duration = AuthConstants.usernameCheckDebounce,
        now: Date = .now,
        digit: @escaping () -> Int = { .random(in: 0...UsernameIdeas.largestDigit) },
        onCreated: @escaping () -> Void = {},
        onCompleted: @escaping () async -> Void
    ) {
        self.backend = backend
        self.debounce = debounce
        self.digit = digit
        self.onCreated = onCreated
        self.onCompleted = onCompleted
        birthday = now.addingTimeInterval(-OnboardingConstants.defaultBirthdayOffset)
    }

    /// The name the sign-in shared, which the new profile goes by until it's changed in Settings.
    public var sharedName: ProfileNames {
        ProfileNames(first: login?.firstName, last: login?.lastName)
    }

    /// Learns which sign-in this is, then fills in a free username from the name it shared unless one's been typed.
    public func loadLogin() async {
        login = await backend.signedInLogin()
        guard username.isEmpty, let name = sharedName.first, let free = await freeUsername(like: name), username.isEmpty else { return }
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
        alternative = nil
        guard username != knownFree else {
            availability = .available
            return
        }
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
            guard !Task.isCancelled else { return }
            availability = available ? .available : .taken
        } catch {
            guard !Task.isCancelled else { return }
            availability = .idle
            errorMessage = AuthErrorMessage.message(for: error)
        }
        guard availability == .taken else { return }
        let free = await freeUsername(like: username)
        if !Task.isCancelled { alternative = free }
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
                knownFree = nil
                availability = .taken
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
        knownFree = free
        username = free
    }

    /// The first free username like this name; nil when none is, or when they can't be checked.
    private func freeUsername(like name: String) async -> String? {
        for idea in UsernameIdeas.ideas(for: name, digit: digit) where idea != username {
            guard let isFree = try? await backend.isUsernameAvailable(idea) else { return nil }
            if isFree { return idea }
        }
        return nil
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
