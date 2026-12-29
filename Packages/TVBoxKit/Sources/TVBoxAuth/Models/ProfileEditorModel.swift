import Foundation
import Observation
import TVBoxCore
import TVBoxOnboarding

/// Edit Profile: the member's names and username as they are, shown as they'd look while they change, and saved together.
@MainActor
@Observable
public final class ProfileEditorModel {
    public var first: String
    public var last: String
    public var display: String
    public var username: String
    public private(set) var isSaving = false
    /// Why the username couldn't be checked, which saving settles anyway.
    public private(set) var checkError: String?
    public private(set) var errorMessage: String?

    private let user: AppUser
    private let backend: ProfileBackend
    private let check: UsernameCheck
    private let onSaved: (AppUser) async -> Void

    init(
        user: AppUser, backend: ProfileBackend, check: UsernameCheck, onSaved: @escaping (AppUser) async -> Void
    ) {
        self.user = user
        self.backend = backend
        self.check = check
        self.onSaved = onSaved
        first = user.firstName ?? ""
        last = user.lastName ?? ""
        display = user.displayName ?? ""
        username = user.username
    }

    public var availability: UsernameAvailability { check.availability }

    /// A free username like the taken one just typed.
    public var alternative: String? { check.alternative }

    /// The member as they'd be with what's typed, a username that can't be used left as it was.
    public var preview: AppUser {
        var edited = user
        edited.firstName = names.first
        edited.lastName = names.last
        edited.displayName = names.display
        if AuthConstants.isValidUsername(username) { edited.username = username }
        return edited
    }

    public var changesUsername: Bool {
        username != user.username
    }

    /// Whether leaving now would lose something typed.
    public var isChanged: Bool {
        changesUsername || changesNames
    }

    public var canSave: Bool {
        !isSaving && isChanged && (!changesUsername || (AuthConstants.isValidUsername(username) && availability != .taken))
    }

    /// Checks a new username once typing rests; the member's own, or only its capitals changed, needs no checking.
    public func checkUsername() async {
        checkError = nil
        guard username.lowercased() != user.username.lowercased() else { return check.reset() }
        do {
            try await check.check(username)
        } catch {
            checkError = AuthErrorMessage.message(for: error)
        }
    }

    /// Puts the free username offered for a taken one in the field.
    public func takeAlternative() {
        guard let alternative else { return }
        check.remember(free: alternative)
        username = alternative
    }

    /// Returns whether everything was saved.
    public func save() async -> Bool {
        guard canSave else { return false }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let edited = preview
        do {
            try await backend.saveNames(userID: user.id, names: names, username: changesUsername ? username : nil)
        } catch {
            errorMessage = message(for: error)
            return false
        }
        await onSaved(edited)
        return true
    }

    public func dismissError() {
        errorMessage = nil
    }

    private func message(for error: any Error) -> String {
        guard changesUsername else { return ProfileErrorMessage.message(for: error) }
        if SupabaseSchema.isTaken(error) {
            check.markTaken()
            return AuthBackendError.usernameTaken.localizedDescription
        }
        if SupabaseSchema.isOverDailyLimit(error) {
            return String(localized: "You've changed your username a lot today. Try again tomorrow.", bundle: .module)
        }
        if SupabaseSchema.isObjectionable(error) {
            return String(localized: "That name or username isn't allowed. Try another.", bundle: .module)
        }
        return ProfileErrorMessage.message(for: error)
    }

    private var changesNames: Bool {
        names != ProfileNames(first: user.firstName, last: user.lastName, display: user.displayName)
    }

    private var names: ProfileNames {
        ProfileNames(first: first, last: last, display: display)
    }
}
