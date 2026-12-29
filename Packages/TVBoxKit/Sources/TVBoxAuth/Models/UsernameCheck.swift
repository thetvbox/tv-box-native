import Foundation
import Observation

/// Whether the username being typed is free, checked once typing rests, with a free one like it when it isn't.
@MainActor
@Observable
final class UsernameCheck {
    private(set) var availability: UsernameAvailability = .idle
    /// A free username like the taken one just typed.
    private(set) var alternative: String?

    /// The last username found free here, so putting it in the field needs no second check.
    @ObservationIgnored private var knownFree: String?
    private let backend: AccountBackend
    private let debounce: Duration
    private let digit: () -> Int

    init(backend: AccountBackend, debounce: Duration, digit: @escaping () -> Int) {
        self.backend = backend
        self.debounce = debounce
        self.digit = digit
    }

    /// Checks one username; throws only when it couldn't be checked, never for a check that newer typing replaced.
    func check(_ username: String) async throws {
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
            throw error
        }
        guard availability == .taken else { return }
        let free = await freeUsername(like: username, besides: username)
        if !Task.isCancelled { alternative = free }
    }

    /// Says nothing about the username, as before anything is typed.
    func reset() {
        availability = .idle
        alternative = nil
    }

    /// The database had the last word: someone took it first.
    func markTaken() {
        knownFree = nil
        availability = .taken
    }

    /// Notes a username already found free, before it goes in the field.
    func remember(free username: String) {
        knownFree = username
    }

    /// The first free username like this name; nil when none is, or when they can't be checked.
    func freeUsername(like name: String, besides current: String = "") async -> String? {
        for idea in UsernameIdeas.ideas(for: name, digit: digit) where idea != current {
            guard let isFree = try? await backend.isUsernameAvailable(idea) else { return nil }
            if isFree { return idea }
        }
        return nil
    }
}
