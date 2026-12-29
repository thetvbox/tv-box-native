import XCTest

/// Edit Profile in Settings: names, a username, and the picture, each shown as it'll look.
final class EditProfileUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openEditor(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: arguments)
        app.waitForHome()
        app.openEditProfile()
        return app
    }

    @MainActor
    func testANewNameSavesOnTheNextTryAndShowsAtOnce() {
        let app = openEditor([UILaunch.failArgument, Fault.saveNames])
        let save = app.buttons[AccessibilityID.EditProfile.save]
        XCTAssertFalse(save.isEnabled)
        app.textFields[AccessibilityID.EditProfile.first].clearAndTypeText("Ada")
        XCTAssertTrue(app.element(containing: "Ada Lee").appears(timeout: UITimeout.element), "shown as it'll look while it's typed")
        let display = app.textFields[AccessibilityID.EditProfile.display]
        app.scroll(to: display)
        display.tapAndType("Countess")
        save.tapWhenReady()
        XCTAssertTrue(app.alerts["Couldn't Save"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()
        save.tapWhenReady()

        XCTAssertTrue(save.disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.editProfile].waitForLabel(containing: "Ada Lee"))
        app.navigationBars["Settings"].buttons["Close"].tap()
        app.openTab("Home")
        app.waitForHome(of: "Countess")
    }

    @MainActor
    func testAUsernameIsCheckedThenChanged() {
        let app = openEditor()
        let username = app.textFields[AccessibilityID.EditProfile.username]
        username.clearAndTypeText("taken")
        XCTAssertTrue(app.anyElement(AccessibilityID.AccountSetup.usernameTaken).appears(timeout: UITimeout.element))
        XCTAssertFalse(app.buttons[AccessibilityID.EditProfile.save].isEnabled)
        username.clearAndTypeText("jordan_lee")
        XCTAssertTrue(app.anyElement(AccessibilityID.AccountSetup.usernameAvailable).appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.EditProfile.save].tapWhenReady()

        XCTAssertTrue(app.buttons[AccessibilityID.Settings.editProfile].waitForLabel(containing: "@jordan_lee"))
        app.navigationBars["Settings"].buttons["Close"].tap()
        XCTAssertTrue(app.element(containing: "@jordan_lee").appears(timeout: UITimeout.element), "on Profile too")
    }

    @MainActor
    func testLeavingWithSomethingTypedAsksFirst() {
        let app = openEditor()
        app.textFields[AccessibilityID.EditProfile.last].clearAndTypeText("Long")
        app.buttons[AccessibilityID.EditProfile.cancel].tap()
        app.buttons.matching(identifier: AccessibilityID.EditProfile.discard).firstMatch.tapWhenReady()

        XCTAssertTrue(app.textFields[AccessibilityID.EditProfile.last].disappears(timeout: UITimeout.element))
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.editProfile].label.contains("Lee"))
    }

    @MainActor
    func testEditProfilePassesTheAudit() throws {
        try audit(openEditor(), skipping: .dynamicType)
    }

    @MainActor
    func testEditProfilePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        try audit(openEditor(UILaunch.darkLargestArguments))
    }
}
