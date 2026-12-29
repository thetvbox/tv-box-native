import XCTest

/// Every page between signing in and Home, for a new account and for an older one missing its birthday.
extension ScreenTourUITests {
    @MainActor
    func testJoiningFromAnInvitation() {
        let app = launch(UILaunch.Scenario.needsAccount, [UITestArgument.invited])
        app.fillInNewAccount(username: "ada_l")
        app.createAccount()
        let paste = app.buttons[AccessibilityID.FirstPicks.pasteInvite]
        XCTAssertTrue(paste.appears(timeout: UITimeout.element))
        capture(app, "06d-invited")
        app.scroll(to: paste)
        paste.tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.FirstPicks.invitedBy).appears())
        capture(app, "06e-invited-by")
    }

    @MainActor
    func testSettingUpTheAccount() {
        let app = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(app.textFields[AccessibilityID.AccountSetup.usernameField].appears())
        capture(app, "05-create-account")
        app.fillInNewAccount(username: "ada")
        capture(app, "06-create-account-filled")
        app.createAccount()
        XCTAssertTrue(app.buttons[AccessibilityID.FirstPicks.show(ShowID.severance)].appears(timeout: UITimeout.element))
        let bear = app.buttons[AccessibilityID.FirstPicks.show(ShowID.bear)]
        app.scroll(to: bear)
        bear.tap()
        capture(app, "06a-first-picks")
        let add = app.buttons[AccessibilityID.Form.submit]
        app.scroll(to: add)
        add.tap()
        app.waitForHomeTile(ShowID.bear)
        // At the largest text sizes the undo toast lies over the tile.
        XCTAssertTrue(app.buttons[AccessibilityID.Undo.button].disappears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Home.card(ShowID.bear)].tap()
        XCTAssertTrue(app.showLead.appears(timeout: UITimeout.element))
        capture(app, "06b-just-started")
        // The undo toast can lie over the row on a short screen.
        XCTAssertTrue(app.buttons[AccessibilityID.Undo.button].disappears(timeout: UITimeout.element))
        let partway = app.buttons[AccessibilityID.Partway.open]
        app.scroll(to: partway)
        partway.tap()
        XCTAssertTrue(app.pickerWheels.firstMatch.appears(timeout: UITimeout.element))
        capture(app, "06c-already-partway")

        let link = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(link.textFields[AccessibilityID.AccountSetup.usernameField].appears())
        link.scrollBesideTheWheel(to: link.buttons[AccessibilityID.AccountSetup.link])
        link.buttons[AccessibilityID.AccountSetup.link].tap()
        XCTAssertTrue(link.textFields[AccessibilityID.Form.emailField].appears())
        capture(link, "07-link-account")

        let taken = launch(UILaunch.Scenario.needsAccount)
        XCTAssertTrue(taken.textFields[AccessibilityID.AccountSetup.usernameField].appears())
        taken.textFields[AccessibilityID.AccountSetup.usernameField].clearAndTypeText("taken\n")
        XCTAssertTrue(taken.buttons[AccessibilityID.AccountSetup.alternative].appears())
        capture(taken, "07a-username-taken")
        taken.buttons[AccessibilityID.AccountSetup.alternative].tap()
        let create = taken.buttons[AccessibilityID.Form.submit]
        taken.scrollBesideTheWheel(to: create)
        create.tap()
        XCTAssertTrue(taken.staticTexts[AccessibilityID.Form.error].appears())
        capture(taken, "07b-what-is-missing")

        let onboarding = launch(UILaunch.Scenario.onboarding)
        XCTAssertTrue(onboarding.staticTexts[AccessibilityID.Onboarding.title].appears())
        capture(onboarding, "08-birthday")
    }
}
