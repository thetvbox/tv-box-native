import Foundation
import TVBoxCore

enum OnboardingError: LocalizedError {
    case underMinimumAge

    var errorDescription: String? {
        String(localized: "You must be at least \(AgePolicy.minimumAge) to use TV Box.", bundle: .module)
    }
}
