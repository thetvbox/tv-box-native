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
        XCTAssertTrue(app.navigationBars["Activity"].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Search")
        XCTAssertTrue(app.navigationBars["Search"].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Profile")
        XCTAssertTrue(app.navigationBars[UILaunch.sampleName].waitForExistence(timeout: UITimeout.navigation))
        app.openTab("Home")
        XCTAssertTrue(app.homeTitle().waitForExistence(timeout: UITimeout.navigation))
    }

    @MainActor
    func testProfileShowsTheUsernameAndSignsOut() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openTab("Profile")

        XCTAssertTrue(app.staticTexts["@tarun"].waitForExistence(timeout: UITimeout.navigation))
        app.buttons[AccessibilityID.Profile.signOut].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.SignIn.passkey].waitForExistence(timeout: UITimeout.element))
    }

    @MainActor
    func testChoosingAnAppearanceSelectsIt() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openTab("Profile")

        let system = app.buttons["System"]
        XCTAssertTrue(system.waitForExistence(timeout: UITimeout.navigation))
        XCTAssertTrue(system.isSelected)

        app.buttons["Dark"].tap()
        XCTAssertTrue(app.buttons["Dark"].isSelected)
        XCTAssertFalse(system.isSelected)
    }

    @MainActor
    func testALockedAppStaysCoveredUntilItIsUnlocked() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.locked)
        let unlock = app.buttons[AccessibilityID.Lock.unlock]
        XCTAssertTrue(unlock.waitForExistence(timeout: UITimeout.element))
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].exists)

        unlock.tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.Lock.title].waitForExistence(timeout: UITimeout.navigation))
    }
}
