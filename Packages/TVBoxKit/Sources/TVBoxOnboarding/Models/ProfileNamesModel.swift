import Foundation
import Observation
import TVBoxCore

/// Settings' Name page: the member's names as they are, saved together once one changes.
@MainActor
@Observable
public final class ProfileNamesModel {
    public var first: String
    public var last: String
    public var display: String
    public private(set) var isSaving = false
    public private(set) var errorMessage: String?

    private let user: AppUser
    private let backend: ProfileBackend
    private let onSaved: (AppUser) -> Void

    public init(user: AppUser, backend: ProfileBackend, onSaved: @escaping (AppUser) -> Void) {
        self.user = user
        self.backend = backend
        self.onSaved = onSaved
        first = user.firstName ?? ""
        last = user.lastName ?? ""
        display = user.displayName ?? ""
    }

    public var canSave: Bool {
        !isSaving && names != ProfileNames(first: user.firstName, last: user.lastName, display: user.displayName)
    }

    /// Returns whether the names were saved.
    public func save() async -> Bool {
        guard canSave else { return false }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        let names = names
        do {
            try await backend.saveNames(userID: user.id, names: names)
        } catch {
            errorMessage = ProfileErrorMessage.message(for: error)
            return false
        }
        var renamed = user
        renamed.firstName = names.first
        renamed.lastName = names.last
        renamed.displayName = names.display
        onSaved(renamed)
        return true
    }

    private var names: ProfileNames {
        ProfileNames(first: first, last: last, display: display)
    }
}
