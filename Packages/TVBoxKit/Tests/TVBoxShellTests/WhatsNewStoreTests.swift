import Foundation
import Testing
@testable import TVBoxShell

@MainActor
struct WhatsNewStoreTests {
    private func freshDefaults() -> UserDefaults {
        let suite = "whats-new-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite) ?? .standard
        defaults.removePersistentDomain(forName: suite)
        return defaults
    }

    @Test func aFreshInstallRemembersTheNotesWithoutShowingThem() {
        let defaults = freshDefaults()
        let store = WhatsNewStore(notesVersion: "1.1", defaults: defaults)
        store.appeared()
        #expect(!store.isShowing)
        #expect(defaults.string(forKey: ShellConstants.whatsNewKey) == "1.1")
    }

    @Test func anUpdateWithNewNotesShowsThemOnce() {
        let defaults = freshDefaults()
        defaults.set("1.0", forKey: ShellConstants.whatsNewKey)

        let store = WhatsNewStore(notesVersion: "1.1", defaults: defaults)
        store.appeared()
        #expect(store.isShowing)
        store.dismiss()
        #expect(!store.isShowing)

        let later = WhatsNewStore(notesVersion: "1.1", defaults: defaults)
        later.appeared()
        #expect(!later.isShowing)
    }

    @Test func notesClosedByQuittingAreOfferedAgain() {
        let defaults = freshDefaults()
        defaults.set("1.0", forKey: ShellConstants.whatsNewKey)
        WhatsNewStore(notesVersion: "1.1", defaults: defaults).appeared()

        let nextLaunch = WhatsNewStore(notesVersion: "1.1", defaults: defaults)
        nextLaunch.appeared()

        #expect(nextLaunch.isShowing)
    }
}
