import XCTest

/// Times the launch and the scrolling of the longest screens, with hitches, for `verify.sh perf`.
final class PerformanceUITests: XCTestCase {
    private static let runSetting = "TVBOX_PERF"
    private static let scrollRounds = 5

    override func setUp() async throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment[Self.runSetting] == nil, "Performance tests run only from verify.sh perf")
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
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.airingArgument])
        app.waitForHome()
        measureScrolling(app.homeScreen)
    }

    @MainActor
    func testScrollingAShow() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openShow()
        measureScrolling(app.descendants(matching: .any)[AccessibilityID.ShowDetail.screen].firstMatch)
    }

    @MainActor
    func testScrollingActivity() {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        measureScrolling(app.descendants(matching: .any)[AccessibilityID.Activity.screen].firstMatch)
    }

    @MainActor
    func testScrollingTheProfile() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.recapArgument] + RecapSeed.december)
        measureScrolling(app.descendants(matching: .any)[AccessibilityID.Profile.screen].firstMatch)
    }

    /// How long a member with ten thousand episodes takes from a tap on their name to their profile, Compare and all.
    @MainActor
    func testOpeningABigProfile() {
        let options = XCTMeasureOptions()
        options.iterationCount = Self.scrollRounds
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.heavyArgument])
        app.buttons[AccessibilityID.Profile.members].tap()
        let ada = app.element(containing: "Ada Lovelace")
        XCTAssertTrue(ada.appears(timeout: UITimeout.element))
        measure(metrics: [XCTClockMetric()], options: options) {
            ada.tap()
            XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
            app.navigationBars.buttons.firstMatch.tap()
            XCTAssertTrue(ada.appears(timeout: UITimeout.element))
        }
    }

    @MainActor
    func testScrollingSearchResults() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSearch()
        measureScrolling(app.descendants(matching: .any)[AccessibilityID.Search.screen].firstMatch)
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
