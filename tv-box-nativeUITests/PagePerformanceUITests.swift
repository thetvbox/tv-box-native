import XCTest

/// The processor time and memory each page takes to open and scroll for a member with ten thousand episodes, for `verify.sh perf`.
final class PagePerformanceUITests: XCTestCase {
    private static let rounds = 3
    private static let flings = 3

    override func setUp() async throws {
        try XCTSkipIf(ProcessInfo.processInfo.environment["TVBOX_PERF"] == nil, "Performance tests run only from verify.sh perf")
        continueAfterFailure = false
    }

    @MainActor
    func testHome() {
        measurePage { app in
            app.waitForHome()
            XCTAssertTrue(app.element(containing: "Running Show 1").appears(timeout: UITimeout.element))
        } open: { app in
            fling(app)
        }
    }

    @MainActor
    func testActivity() {
        measurePage { app in
            app.openTab("Activity")
            XCTAssertTrue(app.anyElement(AccessibilityID.Activity.screen).appears(timeout: UITimeout.element))
            fling(app)
        }
    }

    @MainActor
    func testProfile() {
        measurePage { app in
            app.openTab("Profile")
            XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears(timeout: UITimeout.element))
            fling(app)
        }
    }

    @MainActor
    func testFinished() {
        measurePage { $0.openTab("Profile") } open: { app in
            app.showSection("Finished")
            fling(app)
        }
    }

    @MainActor
    func testDiary() {
        measurePage { $0.openTab("Profile") } open: { app in
            app.showSection("Diary")
            fling(app)
        }
    }

    @MainActor
    func testSearch() {
        measurePage { app in
            app.openSearch()
            fling(app)
        }
    }

    @MainActor
    func testSearchResults() {
        measurePage { $0.openSearch() } open: { app in
            app.searchField().tapAndType("drama")
            XCTAssertTrue(app.anyElement(AccessibilityID.Search.results).appears(timeout: UITimeout.element))
            fling(app)
        }
    }

    @MainActor
    func testShow() {
        measurePage { $0.openSearch() } open: { app in
            app.element(containing: UILaunch.sampleShow).tapWhenReady()
            XCTAssertTrue(app.buttons[AccessibilityID.ShowDetail.lists].appears(timeout: UITimeout.element))
            fling(app)
        }
    }

    @MainActor
    func testMembers() {
        measurePage { $0.openTab("Profile") } open: { app in
            app.buttons[AccessibilityID.Profile.members].tap()
            app.element(containing: "Ada Lovelace").tapWhenReady()
            XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
            fling(app)
        }
    }

    @MainActor
    func testCompare() {
        measurePage { app in
            app.openTab("Profile")
            app.buttons[AccessibilityID.Profile.members].tap()
            app.element(containing: "Ada Lovelace").tapWhenReady()
            XCTAssertTrue(app.buttons[AccessibilityID.MemberProfile.compare].appears(timeout: UITimeout.element))
        } open: { app in
            app.buttons[AccessibilityID.MemberProfile.compare].tap()
            fling(app)
        }
    }

    @MainActor
    func testSettings() {
        measurePage { app in
            app.openSettings()
            fling(app)
        }
    }

    /// Launches afresh each round and gets ready, then measures the app while it opens the page.
    @MainActor
    private func measurePage(_ prepare: (XCUIApplication) -> Void = { _ in }, open: (XCUIApplication) -> Void) {
        let app = XCUIApplication()
        let options = XCTMeasureOptions()
        options.invocationOptions = [.manuallyStart, .manuallyStop]
        options.iterationCount = Self.rounds
        measure(metrics: [XCTCPUMetric(application: app), XCTMemoryMetric(application: app)], options: options) {
            _ = UILaunch.app(
                scenario: UILaunch.Scenario.watching, extraArguments: [UILaunch.heavyArgument, UILaunch.heavyMineArgument]
            )
            app.waitForHome()
            prepare(app)
            app.waitForStillness()
            startMeasuring()
            open(app)
            stopMeasuring()
        }
    }

    @MainActor
    private func fling(_ app: XCUIApplication) {
        for _ in 0..<Self.flings { app.swipeUp(velocity: .fast) }
        for _ in 0..<Self.flings { app.swipeDown(velocity: .fast) }
    }
}
