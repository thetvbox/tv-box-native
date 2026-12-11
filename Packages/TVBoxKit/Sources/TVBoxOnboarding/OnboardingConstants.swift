import Foundation

public nonisolated enum OnboardingConstants {
    public static let maxNameLength = 50
    public static let maxDisplayNameLength = 30
    static let defaultBirthdayAge = 20
    static let secondsPerYear: TimeInterval = 31_557_600
    /// Where the birthday picker starts, so most people scroll a few years rather than decades.
    public static let defaultBirthdayOffset = TimeInterval(defaultBirthdayAge) * secondsPerYear
    static let optionalSteps: [OnboardingStep] = [.displayName]
}
