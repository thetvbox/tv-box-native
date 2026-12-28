import XCTest

final class SignedInUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Taps the confirmation that shares a row's words, not the row itself.
    @MainActor
    private func confirm(_ title: String, besides row: String, in app: XCUIApplication) {
        app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", title, row)).firstMatch.tapWhenReady()
    }

    @MainActor
    func testTheTabBarReachesEverySection() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()

        app.openTab("Activity")
        XCTAssertTrue(app.navigationBars["Activity"].appears(timeout: UITimeout.navigation))
        app.openTab("Search")
        XCTAssertTrue(app.navigationBars["Search"].appears(timeout: UITimeout.navigation))
        app.openTab("Profile")
        XCTAssertTrue(app.navigationBars["Profile"].appears(timeout: UITimeout.navigation))
        app.openTab("Home")
        XCTAssertTrue(app.navigationBars["Home"].appears(timeout: UITimeout.navigation))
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
        confirm("Sign Out", besides: AccessibilityID.Settings.signOut, in: app)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPasskeyThatCannotBeMadeSaysWhyAndDeletingTheAccountSignsOut() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()

        app.buttons[AccessibilityID.Settings.addPasskey].tapWhenReady()
        XCTAssertTrue(app.alerts["Something Went Wrong"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(app.alerts.firstMatch.disappears(timeout: UITimeout.element))

        let delete = app.buttons[AccessibilityID.Settings.deleteAccount]
        app.scroll(to: delete)
        delete.tap()
        confirm("Delete Account", besides: AccessibilityID.Settings.deleteAccount, in: app)
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testSettingsOffersAnAppearanceTheAppLockAndNotifications() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        let system = app.buttons[AccessibilityID.Settings.appearance("system")]
        let dark = app.buttons[AccessibilityID.Settings.appearance("dark")]
        XCTAssertTrue(system.waits(for: \.isSelected, toBe: true, timeout: UITimeout.navigation))
        dark.tap()
        XCTAssertTrue(dark.waits(for: \.isSelected, toBe: true, timeout: UITimeout.element))
        XCTAssertFalse(system.isSelected)

        let appLock = app.switches[AccessibilityID.Settings.appLock]
        app.scroll(to: appLock)
        XCTAssertEqual(appLock.value as? String, "0")
        let notificationSettings = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notificationSettings)
        XCTAssertEqual(notificationSettings.label, "Turn On Notifications", "Asked before there's a show or a person to hear about")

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
    func testNewEpisodesCanBeTurnedOffWhichTakesTheirTimeAway() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        let newEpisodes = app.switches[AccessibilityID.Settings.newEpisodes]
        app.scroll(to: newEpisodes)
        XCTAssertEqual(newEpisodes.value as? String, "1")
        let time = app.anyElement(AccessibilityID.Settings.newEpisodesTime)
        XCTAssertTrue(time.appears(timeout: UITimeout.element))

        newEpisodes.flipWhenReady()

        XCTAssertTrue(newEpisodes.waitForValue("0"))
        XCTAssertTrue(time.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testNotificationsAreAskedAboutOnceTheresAShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.buttons[AccessibilityID.Home.startShow(ShowID.bear)].tapWhenReady()
        app.waitForHomeTile(ShowID.bear)
        app.openSettings()
        let notifications = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notifications)
        XCTAssertTrue(notifications.waitForLabel(containing: "Notification Settings"))
    }

    @MainActor
    func testSettingsOffersToTurnOnNotificationsThatArriveQuietly() {
        let asked = ["-tvbox.notifications.alertsRequested", "YES"]
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UITestArgument.quietPush] + asked)
        app.waitForHome()
        app.openSettings()
        let notifications = app.buttons[AccessibilityID.Settings.notifications]
        app.scroll(to: notifications)
        XCTAssertEqual(notifications.label, "Turn On Notifications")

        notifications.tap()

        XCTAssertTrue(notifications.waitForLabel(containing: "Notification Settings"))
    }

    @MainActor
    func testTheBellCountsNewNotificationsWhichOpenWhatTheyAreAboutAndAreThenSeen() {
        // The list loads a moment late, so it shows it's loading first.
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: [UILaunch.slowArgument, Fault.notifications])
        app.waitForHome()
        app.bell(labelled: "label BEGINSWITH %@", "Notifications, 3 new").tapWhenReady()
        app.button(containing: "@ada started following you").tapWhenReady()
        XCTAssertTrue(app.element(containing: "No One Found").appears(timeout: UITimeout.navigation))
        app.goBack()
        XCTAssertTrue(app.element(containing: "@ada finished Andor · 12 episodes").appears(timeout: UITimeout.navigation))
        XCTAssertTrue(app.element(containing: "@ada rated Severance, 4.5 stars").exists)

        app.button(containing: "@ada rated Severance").tapWhenReady()

        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.screen).appears(timeout: UITimeout.navigation))
        app.waitForStillness()
        app.goBack()
        app.buttons["Close"].tapWhenReady()
        XCTAssertTrue(app.bell(labelled: "label == %@", "Notifications").appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testWhatsNewShowsOnceAfterAnUpdate() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: UILaunch.updatedArguments)
        app.waitForHome()

        app.buttons[AccessibilityID.Settings.whatsNewContinue].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Settings.whatsNewContinue].disappears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testSettingsShowsTheLegalPagesTheCreditsAndTheOpenSourceLicenses() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        for (identifier, title) in [
            (AccessibilityID.Settings.terms, "Terms of Use"), (AccessibilityID.Settings.privacy, "Privacy Policy")
        ] {
            let row = app.buttons[identifier]
            app.scroll(to: row)
            row.tap()
            XCTAssertTrue(app.navigationBars[title].appears(timeout: UITimeout.navigation))
            app.navigationBars[title].buttons.firstMatch.tap()
        }
        for identifier in [AccessibilityID.Settings.rate, AccessibilityID.Settings.contact] {
            let link = app.anyElement(identifier)
            app.scroll(to: link)
            XCTAssertTrue(link.exists)
        }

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
}
