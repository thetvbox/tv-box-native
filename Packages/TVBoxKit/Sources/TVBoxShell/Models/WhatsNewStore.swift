import Foundation
import Observation

/// Shows What's New once after an update brings new notes, the way Apple's apps do; a fresh install has nothing to catch up on.
@MainActor
@Observable
public final class WhatsNewStore {
    /// Whether the What's New sheet is up.
    public var isShowing = false

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let notesVersion: String

    /// `notesVersion` is the release the current notes describe.
    public init(notesVersion: String, defaults: UserDefaults = .standard) {
        self.notesVersion = notesVersion
        self.defaults = defaults
    }

    /// Called once the signed-in app appears: offers the notes if this device last saw older ones, and remembers these.
    public func appeared() {
        let seen = defaults.string(forKey: ShellConstants.whatsNewKey)
        defaults.set(notesVersion, forKey: ShellConstants.whatsNewKey)
        guard let seen, seen != notesVersion else { return }
        isShowing = true
    }
}
