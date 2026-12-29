import XCTest

/// Passkeys in Settings: what one is for, the ones there are, and taking one away.
final class PasskeysUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openPasskeys(_ scenario: String, _ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: scenario, extraArguments: arguments)
        app.waitForHome()
        app.openSettings()
        app.openPasskeys()
        return app
    }

    @MainActor
    func testSomeoneWithoutAPasskeyIsToldWhatItsForAndWhyOneCannotBeMade() {
        let app = openPasskeys(UILaunch.Scenario.ready)
        XCTAssertTrue(app.element(containing: "Sign In With Just a Glance").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Email Code").exists)
        app.buttons[AccessibilityID.Passkeys.add].tap()
        XCTAssertTrue(app.alerts["Something Went Wrong"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(app.alerts.firstMatch.disappears(timeout: UITimeout.element))
    }

    @MainActor
    func testAPasskeySaysWhereItsKeptAndCanBeTakenAway() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSettings()
        let row = app.buttons[AccessibilityID.Settings.passkeys]
        XCTAssertTrue(row.waitForLabel(containing: "On"))
        app.openPasskeys()
        XCTAssertTrue(app.element(containing: "Apple Passwords").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.element(containing: "Last used").exists)

        app.buttons[AccessibilityID.Passkeys.remove].tap()
        app.buttons.matching(identifier: AccessibilityID.Passkeys.confirmRemove).firstMatch.tapWhenReady()

        XCTAssertTrue(app.element(containing: "Sign In With Just a Glance").appears(timeout: UITimeout.element))
        app.goBack()
        XCTAssertTrue(row.waitForLabel(containing: "Off"))
    }

    @MainActor
    func testPasskeysThatCannotBeReadCanBeAskedForAgain() {
        let app = openPasskeys(
            UILaunch.Scenario.watching, [UILaunch.failArgument, Fault.passkeys, UILaunch.failArgument, Fault.passkeys]
        )
        app.retry(AccessibilityID.Passkeys.retry)
        XCTAssertTrue(app.element(containing: "Apple Passwords").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testPasskeysPassTheAudit() throws {
        let app = openPasskeys(UILaunch.Scenario.watching)
        XCTAssertTrue(app.element(containing: "Apple Passwords").appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
    }

    @MainActor
    func testPasskeysPassTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = openPasskeys(UILaunch.Scenario.ready, UILaunch.darkLargestArguments)
        XCTAssertTrue(app.buttons[AccessibilityID.Passkeys.add].appears(timeout: UITimeout.element))
        try audit(app)
    }
}
