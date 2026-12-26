import Foundation
import Testing
@testable import TVBoxShell
import TVBoxTestSupport

@MainActor
struct ViewingPreferencesTests {
    private let suite = TestDefaults()
    private var defaults: UserDefaults { suite.values }

    @Test func showsSpoilersAndReportsOnShakeUntilToldOtherwise() {
        let preferences = ViewingPreferences(defaults: defaults)
        #expect(!preferences.hidesSpoilers)
        #expect(preferences.reportsOnShake)
    }

    @Test func remembersBothChoicesOnThisDevice() {
        let preferences = ViewingPreferences(defaults: defaults)
        preferences.setHidesSpoilers(true)
        preferences.setReportsOnShake(false)

        let reopened = ViewingPreferences(defaults: defaults)
        #expect(reopened.hidesSpoilers)
        #expect(!reopened.reportsOnShake)
    }
}
