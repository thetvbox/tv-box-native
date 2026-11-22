import Foundation
import Testing
@testable import TVBoxShell

@MainActor
struct ViewingPreferencesTests {
    private func freshDefaults() -> UserDefaults {
        let suite = "viewing-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func showsSpoilersAndReportsOnShakeUntilToldOtherwise() {
        let preferences = ViewingPreferences(defaults: freshDefaults())
        #expect(!preferences.hidesSpoilers)
        #expect(preferences.reportsOnShake)
    }

    @Test func remembersBothChoicesOnThisDevice() {
        let defaults = freshDefaults()
        let preferences = ViewingPreferences(defaults: defaults)
        preferences.setHidesSpoilers(true)
        preferences.setReportsOnShake(false)

        let reopened = ViewingPreferences(defaults: defaults)
        #expect(reopened.hidesSpoilers)
        #expect(!reopened.reportsOnShake)
    }
}
