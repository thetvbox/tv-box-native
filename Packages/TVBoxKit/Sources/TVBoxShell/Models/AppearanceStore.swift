import Foundation
import Observation

/// The person's appearance choice, remembered on this device.
@MainActor
@Observable
public final class AppearanceStore {
    public private(set) var preference: AppearancePreference

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        preference = defaults.string(forKey: ShellConstants.appearanceKey).flatMap(AppearancePreference.init(rawValue:)) ?? .system
    }

    /// Switches to the given appearance and remembers it.
    public func choose(_ preference: AppearancePreference) {
        self.preference = preference
        defaults.set(preference.rawValue, forKey: ShellConstants.appearanceKey)
    }
}
