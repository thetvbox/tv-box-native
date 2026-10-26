import Foundation

public nonisolated enum OnboardingConstants {
    static let minimumAge = 13
    public static let maxNameLength = 50
    public static let maxDisplayNameLength = 30
    static let defaultBirthdayAge = 20
    static let secondsPerYear: TimeInterval = 31_557_600
    static let defaultBirthdayOffset = TimeInterval(defaultBirthdayAge) * secondsPerYear
    static let optionalSteps: [OnboardingStep] = [.displayName]
}
