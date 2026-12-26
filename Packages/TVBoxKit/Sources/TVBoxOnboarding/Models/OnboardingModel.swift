import Foundation
import Observation
import TVBoxCore

/// Asks for the birthday an older account never gave, then marks its profile complete.
@MainActor
@Observable
public final class OnboardingModel {
    public private(set) var birthday: Date
    public private(set) var hasPickedBirthday = false
    public private(set) var isSaving = false
    public private(set) var errorMessage: String?

    private let user: AppUser
    private let backend: ProfileBackend
    private let onFinished: () async -> Void

    public init(user: AppUser, backend: ProfileBackend, now: Date = .now, onFinished: @escaping () async -> Void) {
        self.user = user
        self.backend = backend
        self.onFinished = onFinished
        birthday = now.addingTimeInterval(-OnboardingConstants.defaultBirthdayOffset)
    }

    public func pickBirthday(_ date: Date) {
        birthday = date
        hasPickedBirthday = true
        errorMessage = nil
    }

    /// Saves the birthday, or says what's still needed.
    public func finish() async {
        guard !isSaving else { return }
        if let problem = BirthdayRules.problem(with: birthday, isPicked: hasPickedBirthday) {
            errorMessage = problem.errorDescription
            return
        }
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await backend.saveBirthday(userID: user.id, date: birthday)
            try await backend.completeProfile(userID: user.id)
            await onFinished()
        } catch {
            errorMessage = ProfileErrorMessage.message(for: error)
        }
    }
}
