import Foundation
import SwiftUI
import Testing
@testable import TVBoxShell
import TVBoxTestSupport

@MainActor
struct AppearanceStoreTests {
    private let suite = TestDefaults()
    private var defaults: UserDefaults { suite.values }

    @Test func followsTheSystemUntilAChoiceIsMade() {
        #expect(AppearanceStore(defaults: defaults).preference == .system)
    }

    @Test func remembersTheChoiceOnThisDevice() {
        AppearanceStore(defaults: defaults).choose(.dark)
        #expect(AppearanceStore(defaults: defaults).preference == .dark)
    }

    @Test func anUnknownStoredValueFallsBackToTheSystem() {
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
