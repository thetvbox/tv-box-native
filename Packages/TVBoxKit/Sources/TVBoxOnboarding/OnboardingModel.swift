import Foundation
import Observation
import TVBoxCore

/// Walks the missing required steps, then the optional ones, saving each answer as it's given.
@MainActor
@Observable
public final class OnboardingModel {
    public let user: AppUser
    public let steps: [OnboardingStep]
    public private(set) var stepIndex = 0
    public private(set) var isSaving = false
    public private(set) var errorMessage: String?

    public var firstName: String
    public var lastName: String
    public private(set) var birthday: Date
    public private(set) var hasPickedBirthday = false
    public var displayName: String
    private let backend: ProfileBackend
    private let onFinished: () async -> Void

    public init(
        user: AppUser,
        missingSteps: [OnboardingStep],
        backend: ProfileBackend,
        now: Date = .now,
        onFinished: @escaping () async -> Void
    ) {
        self.user = user
        self.steps = missingSteps + OnboardingConstants.optionalSteps
        self.backend = backend
        self.onFinished = onFinished
        firstName = user.firstName ?? ""
        lastName = user.lastName ?? ""
        displayName = user.displayName ?? ""
        birthday = now.addingTimeInterval(-OnboardingConstants.defaultBirthdayOffset)
    }

    public var currentStep: OnboardingStep { steps[stepIndex] }
    public var isLastStep: Bool { stepIndex == steps.count - 1 }
    public var canGoBack: Bool { stepIndex > 0 && !isSaving }

    public var canContinue: Bool {
        guard !isSaving else { return false }
        switch currentStep {
        case .name: return !trimmed(firstName).isEmpty && !trimmed(lastName).isEmpty
        case .birthday: return hasPickedBirthday
        case .displayName: return true
        }
    }

    public func pickBirthday(_ date: Date) {
        birthday = date
        hasPickedBirthday = true
    }

    public func advance() async {
        await moveOn { try await saveCurrentStep() }
    }

    /// Optional steps only; required steps have no skip.
    public func skip() async {
        guard !currentStep.isRequired else { return }
        await moveOn {}
    }

    public func goBack() {
        guard canGoBack else { return }
        errorMessage = nil
        stepIndex -= 1
    }

    /// Runs `beforeMoving`, then goes to the next step or completes the profile after the last one.
    private func moveOn(after beforeMoving: () async throws -> Void) async {
        errorMessage = nil
        isSaving = true
        defer { isSaving = false }
        do {
            try await beforeMoving()
            if isLastStep {
                try await backend.completeProfile(userID: user.id)
                await onFinished()
            } else {
                stepIndex += 1
            }
        } catch {
            errorMessage = Self.message(for: error)
        }
    }

    /// Our own messages as they are; a dropped connection or a database error in words a member understands.
    private static func message(for error: any Error) -> String {
        if let error = error as? OnboardingError, let message = error.errorDescription { return message }
        if let error = error as? BackendError, let message = error.errorDescription { return message }
        if error is URLError { return String(localized: "You're offline. Check your connection and try again.", bundle: .module) }
        if SupabaseSchema.isObjectionable(error) { return String(localized: "That name isn't allowed. Try another.", bundle: .module) }
        return String(localized: "Couldn't save your profile. Try again.", bundle: .module)
    }

    private func saveCurrentStep() async throws {
        switch currentStep {
        case .name:
            let first = trimmed(firstName, limit: OnboardingConstants.maxNameLength)
            let last = trimmed(lastName, limit: OnboardingConstants.maxNameLength)
            try await backend.saveName(userID: user.id, firstName: first, lastName: last)
        case .birthday:
            guard BirthdayRules.isOldEnough(birthday) else { throw OnboardingError.underMinimumAge }
            try await backend.saveBirthday(userID: user.id, date: birthday)
        case .displayName:
            let name = trimmed(displayName, limit: OnboardingConstants.maxDisplayNameLength)
            try await backend.saveDisplayName(userID: user.id, displayName: name.isEmpty ? nil : name)
        }
    }

    private func trimmed(_ value: String) -> String {
        value.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Trimmed and cut off at the limit, so a stored name never exceeds it.
    private func trimmed(_ value: String, limit: Int) -> String {
        trimmed(String(trimmed(value).prefix(limit)))
    }
}
