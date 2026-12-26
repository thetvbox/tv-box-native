import Foundation
import TVBoxCore

public enum OnboardingError: LocalizedError {
    case birthdayNotPicked
    case underMinimumAge

    public var errorDescription: String? {
        switch self {
        case .birthdayNotPicked:
            String(localized: "Pick your birthday, so we can confirm you're old enough for TV Box.", bundle: .module)
        case .underMinimumAge:
            String(localized: "You must be at least \(AgePolicy.minimumAge) to use TV Box.", bundle: .module)
        }
    }
}
