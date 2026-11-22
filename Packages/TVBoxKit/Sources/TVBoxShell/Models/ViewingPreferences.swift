import Foundation
import Observation

/// How the person likes episodes shown and problems reported, remembered on this device.
@MainActor
@Observable
public final class ViewingPreferences {
    /// Blurs the stills and synopses of episodes after the next one to watch.
    public private(set) var hidesSpoilers: Bool
    /// Shaking the phone offers to report a problem.
    public private(set) var reportsOnShake: Bool

    @ObservationIgnored private let defaults: UserDefaults

    public init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        hidesSpoilers = defaults.bool(forKey: ShellConstants.hideSpoilersKey)
        reportsOnShake = defaults.object(forKey: ShellConstants.reportOnShakeKey) as? Bool ?? true
    }

    public func setHidesSpoilers(_ hides: Bool) {
        hidesSpoilers = hides
        defaults.set(hides, forKey: ShellConstants.hideSpoilersKey)
    }

    public func setReportsOnShake(_ reports: Bool) {
        reportsOnShake = reports
        defaults.set(reports, forKey: ShellConstants.reportOnShakeKey)
    }
}
