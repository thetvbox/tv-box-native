import Foundation
import TVBoxCore

public enum OnboardingError: LocalizedError {
    case underMinimumAge

    public var errorDescription: String? {
        String(localized: "You must be at least \(AgePolicy.minimumAge) to use TV Box.", bundle: .module)
    }
}
