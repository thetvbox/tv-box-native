import XCTest

final class CatchUpUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    static func openCatchUp(extraArguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: extraArguments)
        app.waitForHome()
        app.openShow()
        let catchUp = app.buttons[AccessibilityID.ShowDetail.catchUp]
        app.scroll(to: catchUp)
        catchUp.tap()
        XCTAssertTrue(app.element(containing: "Helly wants out").appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testCatchMeUpRetellsTheShowSoFarAndWritesAgain() {
        let app = Self.openCatchUp()

        XCTAssertTrue(app.navigationBars["Catch Me Up"].exists)
        app.buttons[AccessibilityID.ShowDetail.catchUpAgain].tapWhenReady()

        XCTAssertTrue(app.element(containing: "Helly wants out").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testACatchUpThatFailsOffersToTryAgain() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.failArgument, "write(prompt:instructions:)"])
        app.waitForHome()
        app.openShow()
        let catchUp = app.buttons[AccessibilityID.ShowDetail.catchUp]
        app.scroll(to: catchUp)
        catchUp.tap()
        XCTAssertTrue(app.element(containing: "Couldn't Catch You Up").appears(timeout: UITimeout.element))

        app.buttons["Try Again"].tap()

        XCTAssertTrue(app.element(containing: "Helly wants out").appears(timeout: UITimeout.element))
    }

    @MainActor
    func testAWidgetsLinkOpensTheShow() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()

        app.open(try XCTUnwrap(URL(string: "tvbox://show?id=95396&name=Severance")))

        XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.share].appears(timeout: UITimeout.element))
    }
}
