import XCTest

final class SignedInUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    func testTheTabBarReachesEverySection() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        app.openTab("Activity")
        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Activity.scope].appears(timeout: UITimeout.navigation))
        app.openTab("Search")
        XCTAssertTrue(app.navigationBars["Search"].appears(timeout: UITimeout.navigation))
        app.openTab("Profile")
        XCTAssertTrue(app.navigationBars["Profile"].appears(timeout: UITimeout.navigation))
        app.openTab("Home")
        XCTAssertTrue(app.homeTitle(for: UILaunch.sampleName).appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsShowsTheUsernameAndSignsOutAfterConfirming() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        XCTAssertTrue(app.element(containing: "@jordan").appears(timeout: UITimeout.navigation))
        let signOut = app.buttons[AccessibilityID.Settings.signOut]
        app.scroll(to: signOut)
        signOut.tap()
        let confirm = app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Sign Out", AccessibilityID.Settings.signOut)
        ).firstMatch
        XCTAssertTrue(confirm.appears(timeout: UITimeout.navigation))
        confirm.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testDeletingTheAccountAfterConfirmingSignsOut() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        XCTAssertTrue(app.buttons[AccessibilityID.Settings.addPasskey].appears(timeout: UITimeout.navigation))
        let delete = app.buttons[AccessibilityID.Settings.deleteAccount]
        app.scroll(to: delete)
        delete.tap()
        let confirm = app.buttons.matching(
            NSPredicate(format: "label == %@ AND identifier != %@", "Delete Account", AccessibilityID.Settings.deleteAccount)
        ).firstMatch
        XCTAssertTrue(confirm.appears(timeout: UITimeout.navigation))
        confirm.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testChoosingAnAppearanceSelectsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let system = app.buttons[AccessibilityID.Settings.appearance("system")]
        let dark = app.buttons[AccessibilityID.Settings.appearance("dark")]
        XCTAssertTrue(system.appears(timeout: UITimeout.navigation))
        XCTAssertTrue(system.isSelected)

        dark.tap()
        XCTAssertTrue(dark.isSelected)
        XCTAssertFalse(system.isSelected)
    }

    @MainActor
    func testSettingsOffersTheAppLockAndNotifications() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let appLock = app.switches[AccessibilityID.Settings.appLock]
        app.scroll(to: appLock)
        XCTAssertEqual(appLock.value as? String, "0")
        let notificationSettings = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notificationSettings)
        XCTAssertEqual(notificationSettings.label, "Notification Settings", "Signing in should have asked for notifications already")

        let digest = app.switches[AccessibilityID.Settings.weeklyDigest]
        let reactions = app.switches[AccessibilityID.Settings.reactionPushes]
        app.scroll(to: reactions)
        // A tap while the list is still settling only stops it.
        app.waitForStillness()
        XCTAssertEqual(digest.value as? String, "1")
        digest.flipWhenReady()
        XCTAssertTrue(digest.waitForValue("0"))
        XCTAssertEqual(reactions.value as? String, "1")
        reactions.flipWhenReady()
        XCTAssertTrue(reactions.waitForValue("0"))
    }

    @MainActor
    func testSettingsOffersToTurnOnNotificationsThatArriveQuietly() {
        let asked = ["-tvbox.notifications.alertsRequested", "YES"]
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: ["-uitest-quiet-push"] + asked)
        app.waitForHome()
        app.openSettings()
        let notifications = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notifications)
        XCTAssertEqual(notifications.label, "Turn On Notifications")

        notifications.tap()

        XCTAssertTrue(notifications.waitForLabel(containing: "Notification Settings"))
    }

    @MainActor
    func testALockedAppStaysCoveredUntilItIsUnlocked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        let unlock = app.buttons[AccessibilityID.Lock.unlock]
        XCTAssertTrue(unlock.appears(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].exists)

        unlock.tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testTheBellShowsNewNotificationsAndOpeningThemMarksThemSeen() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        let bell = app.bell(labelled: "label BEGINSWITH %@", "Notifications, 3 new")
        XCTAssertTrue(bell.appears(timeout: UITimeout.navigation))

        bell.tap()
        XCTAssertTrue(app.element(containing: "@ada started following you").appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada rated Severance, 4.5 stars").exists)

        app.buttons["Close"].tap()
        XCTAssertTrue(app.bell(labelled: "label == %@", "Notifications").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testANotificationOpensTheShowItIsAbout() {
        // The list loads a moment late, so it shows it's loading first.
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, Fault.notifications])
        app.waitForHome()
        app.bell(labelled: "label BEGINSWITH %@", "Notifications").tapWhenReady()
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "@ada started following you")).firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(containing: "No One Found").appears(timeout: UITimeout.navigation))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.element(containing: "@ada finished Andor · 12 episodes").appears(timeout: UITimeout.navigation))

        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "@ada rated Severance")).firstMatch.tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.ShowDetail.screen].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testWhatsNewShowsOnceAfterAnUpdate() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.updatedArguments)
        app.waitForHome()

        app.buttons[AccessibilityID.Settings.whatsNewContinue].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].disappears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsCreditsTheShowDataAndTheOpenSourceLicenses() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let credits = app.buttons[AccessibilityID.Settings.credits]
        app.scroll(to: credits)
        credits.tap()
        XCTAssertTrue(app.element(containing: "not endorsed or certified by TMDB").appears(timeout: UITimeout.navigation))
        let movieOfTheNight = app.element(containing: "Streaming Availability API by Movie of the Night")
        app.scroll(to: movieOfTheNight)
        XCTAssertTrue(movieOfTheNight.exists)

        let acknowledgements = app.buttons[AccessibilityID.Settings.acknowledgements]
        app.scroll(to: acknowledgements)
        acknowledgements.tap()
        app.element(containing: "Supabase Swift").tapWhenReady()
        XCTAssertTrue(app.element(containing: "Copyright (c) 2021 Supabase").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsShowsTheTermsAndPrivacyPolicy() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        let pages = [(AccessibilityID.Settings.terms, "Terms of Use"), (AccessibilityID.Settings.privacy, "Privacy Policy")]
        for (identifier, title) in pages {
            let row = app.buttons[identifier]
            app.scroll(to: row)
            row.tap()
            XCTAssertTrue(app.navigationBars[title].appears(timeout: UITimeout.navigation))
            app.navigationBars[title].buttons.firstMatch.tap()
        }
        let contact = app.descendants(matching: .any).matching(identifier: AccessibilityID.Settings.contact).firstMatch
        app.scroll(to: contact)
        XCTAssertTrue(contact.exists)
    }
}
