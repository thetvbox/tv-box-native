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

    public private(set) var state: State = .checking

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    /// Lets someone in where no check is required or Apple says they're an adult; a check that fails can be tried again.
    public func verify(isRequired: () async throws -> Bool, declaredAge: () async throws -> DeclaredAge) async {
        guard !defaults.bool(forKey: ShellConstants.ageConfirmedKey) else {
            state = .allowed
            return
        }
        state = .checking
        // Where Apple can't say whether the law applies, the birthday given at sign-up stands.
        guard (try? await isRequired()) == true else {
            state = .allowed
            return
        }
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
