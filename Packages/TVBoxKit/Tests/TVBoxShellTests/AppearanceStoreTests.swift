import Foundation
import SwiftUI
import Testing
@testable import TVBoxShell

@MainActor
struct AppearanceStoreTests {
    private func freshDefaults() -> UserDefaults {
        let suite = "appearance-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func followsTheSystemUntilAChoiceIsMade() {
        #expect(AppearanceStore(defaults: freshDefaults()).preference == .system)
    }

    @Test func remembersTheChoiceOnThisDevice() {
        let defaults = freshDefaults()
        AppearanceStore(defaults: defaults).choose(.dark)
        #expect(AppearanceStore(defaults: defaults).preference == .dark)
    }

    @Test func anUnknownStoredValueFallsBackToTheSystem() {
        let defaults = freshDefaults()
        defaults.set("sepia", forKey: ShellConstants.appearanceKey)
        #expect(AppearanceStore(defaults: defaults).preference == .system)
    }

    @Test func eachChoiceMapsToItsColourScheme() {
        #expect(AppearancePreference.system.colorScheme == nil)
        #expect(AppearancePreference.light.colorScheme == .light)
        #expect(AppearancePreference.dark.colorScheme == .dark)
        #expect(AppearancePreference.allCases.map(\.id) == ["system", "light", "dark"])
    }
}
