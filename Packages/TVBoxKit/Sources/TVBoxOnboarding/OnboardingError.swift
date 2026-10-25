import Foundation

enum OnboardingError: LocalizedError {
    case underMinimumAge

    var errorDescription: String? {
        String(localized: "You must be at least \(OnboardingConstants.minimumAge) to use TV Box.", bundle: .module)
    }
}
