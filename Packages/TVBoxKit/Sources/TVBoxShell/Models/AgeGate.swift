import Foundation
import Observation

/// What Apple's Declared Age Range says about someone, reduced to what the gate needs.
public nonisolated enum DeclaredAge: Sendable {
    case adult
    case minor
    case declined
}

/// Keeps TV Box to adults where the law has apps check age through Apple, asking once on each device and remembering an adult.
@MainActor
@Observable
public final class AgeGate {
    public enum State: Equatable, Sendable {
        case checking
        case allowed
        case underage
        case failed
    }

    public private(set) var state: State

    @ObservationIgnored private let defaults: UserDefaults

    /// An adult remembered on this device goes straight in, without waiting on Apple.
    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        state = defaults.bool(forKey: ShellConstants.ageConfirmedKey) ? .allowed : .checking
    }

    /// Lets someone in where no check is required or Apple says they're an adult, then keeps them in until the app quits.
    public func verify(isRequired: () async throws -> Bool, declaredAge: () async throws -> DeclaredAge) async {
        guard state != .allowed else { return }
        // Where Apple can't say whether the law applies, the birthday given at sign-up stands.
        guard (try? await isRequired()) == true else {
            state = .allowed
            return
        }
        state = .checking
        do {
            switch try await declaredAge() {
            case .adult:
                defaults.set(true, forKey: ShellConstants.ageConfirmedKey)
                state = .allowed
            case .minor, .declined:
                state = .underage
            }
        } catch {
            state = .failed
        }
    }
}
