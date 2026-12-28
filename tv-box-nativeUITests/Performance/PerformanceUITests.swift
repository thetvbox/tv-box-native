import XCTest

extension XCTestCase {
    /// Performance tests run only from `verify.sh perf`, which sets this.
    func skipUnlessTiming() throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment["TVBOX_PERF"] == nil, "Runs only from verify.sh perf")
    }
}

/// Times the launch and the scrolling of the longest screens, with hitches, for `verify.sh perf`.
final class PerformanceUITests: XCTestCase {
    private static let scrollRounds = 5

    override func setUp() async throws {
        try skipUnlessTiming()
        continueAfterFailure = false
    }

    @MainActor
    func testLaunchingToHome() {
        let app = XCUIApplication()
        app.launchArguments = [UILaunch.offlineArgument, UILaunch.scenarioArgument, UILaunch.Scenario.watching] + UILaunch.languageArguments
        measure(metrics: [XCTApplicationLaunchMetric(waitUntilResponsive: true)]) {
            app.launch()
            app.terminate()
        }
    }

    @MainActor
    func testScrollingHome() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.airing])
        app.waitForHome()
        measureScrolling(app.homeScreen)
    }

    @MainActor
    func testScrollingAShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()
        measureScrolling(app.anyElement(AccessibilityID.ShowDetail.screen))
    }

    @MainActor
    func testScrollingActivity() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        measureScrolling(app.anyElement(AccessibilityID.Activity.screen))
    }

    @MainActor
    func testScrollingTheProfile() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.recap] + RecapSeed.december)
        measureScrolling(app.anyElement(AccessibilityID.Profile.screen))
    }

    /// How long a member with ten thousand episodes takes from a tap on their name to their profile, Compare and all.
    @MainActor
    func testOpeningABigProfile() {
        let options = XCTMeasureOptions()
        options.iterationCount = Self.scrollRounds
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.heavy])
        app.buttons[AccessibilityID.Activity.findPeople].tap()
        let ada = app.buttons[AccessibilityID.Members.row("ada")]
        XCTAssertTrue(ada.appears(timeout: UITimeout.element))
        measure(metrics: [XCTClockMetric()], options: options) {
            ada.tap()
            XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
            app.goBack()
            XCTAssertTrue(ada.appears(timeout: UITimeout.element))
        }
    }

    @MainActor
    func testScrollingSearchResults() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        measureScrolling(app.anyElement(AccessibilityID.Search.screen))
    }

    /// Flings the screen up and back down, timing each fling and its deceleration with the frames that came late.
    @MainActor
    private func measureScrolling(_ screen: XCUIElement) {
        XCTAssertTrue(screen.appears(timeout: UITimeout.element))
        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStop]
        options.iterationCount = Self.scrollRounds
        measure(metrics: [XCTOSSignpostMetric.scrollingAndDecelerationMetric], options: options) {
            screen.swipeUp(velocity: .fast)
            stopMeasuring()
            screen.swipeDown(velocity: .fast)
        }
    }
}
