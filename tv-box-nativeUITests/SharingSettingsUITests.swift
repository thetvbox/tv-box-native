import XCTest

/// Who sees what you watch, and whether searching finds you, in Settings.
final class SharingSettingsUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func open(extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: extraArguments)
        app.openSharingSettings()
        return app
    }

    @MainActor
    func testOnlyApprovedPeopleSeeItUntilYouAgreeToLetAnyone() {
        let app = open()
        let approved = app.buttons[AccessibilityID.Settings.approvedOnly]
        let anyone = app.buttons[AccessibilityID.Settings.anyone]
        XCTAssertTrue(approved.appears(timeout: UITimeout.element))
        XCTAssertTrue(approved.isSelected)

        anyone.tap()
        XCTAssertFalse(anyone.isSelected, "nothing opens until it's confirmed")
        app.buttons[AccessibilityID.Settings.confirmAnyone].firstMatch.tapWhenReady()

        XCTAssertTrue(UIWait.until(UITimeout.element) { anyone.isSelected && !approved.isSelected })
        approved.tap()
        XCTAssertTrue(UIWait.until(UITimeout.element) { approved.isSelected })
    }

    @MainActor
    func testAChoiceThatDoesntSaveGoesBackAndSaysSo() {
        let app = open(extraArguments: [
            UILaunch.failArgument, Fault.readPrivacy, UILaunch.failArgument, Fault.savePrivacy
        ])
        app.retry(AccessibilityID.Settings.retrySharing)
        let findable = app.switches[AccessibilityID.Settings.findable]
        XCTAssertTrue(findable.appears(timeout: UITimeout.element))

        findable.switches.firstMatch.tap()

        XCTAssertTrue(app.alerts["Couldn't Save"].appears(timeout: UITimeout.element))
        app.alerts.buttons.firstMatch.tap()
        XCTAssertEqual(findable.value as? String, "1")
    }
}
