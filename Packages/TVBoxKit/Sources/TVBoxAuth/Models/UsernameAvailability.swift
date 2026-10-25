import Foundation

public enum UsernameAvailability: Equatable, Sendable {
    case idle
    case invalid
    case checking
    case available
    case taken
}
