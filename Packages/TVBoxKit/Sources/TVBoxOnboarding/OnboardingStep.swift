import Foundation

/// Required steps must be completed; optional steps can be skipped.
public enum OnboardingStep: Equatable, Hashable, Sendable {
    case name
    case birthday
    case displayName

    public var isRequired: Bool {
        switch self {
        case .name, .birthday: true
        case .displayName: false
        }
    }
}
