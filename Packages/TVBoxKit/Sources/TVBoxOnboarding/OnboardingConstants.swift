import Foundation

nonisolated enum OnboardingConstants {
    static let minimumAge = 13
    static let defaultBirthdayAge = 20
    static let secondsPerYear: TimeInterval = 31_557_600
    static let defaultBirthdayOffset = TimeInterval(defaultBirthdayAge) * secondsPerYear
    static let optionalSteps: [OnboardingStep] = [.displayName]
}
