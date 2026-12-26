import XCTest

/// The camera inside the search field, with a bundled picture standing in for what it sees.
final class SearchCameraUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openCamera(seeing picture: String?, _ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.app(
            scenario: UILaunch.Scenario.ready, extraArguments: (picture.map { [UITestArgument.camera, $0] } ?? []) + arguments
        )
        app.waitForHome()
        app.openSearch()
        app.buttons[AccessibilityID.Search.camera].tapWhenReady()
        return app
    }

    @MainActor
    func testThePictureOfAPosterOpensItsShow() {
        let app = openCamera(seeing: "OfflineImportPoster.png")

        app.buttons[AccessibilityID.Search.shutter].tapWhenReady()
        let open = app.buttons[AccessibilityID.Search.openFound]
        XCTAssertTrue(open.appears(timeout: UITimeout.element))
        app.waitForStillness()
        open.tap()

        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.screen).appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAPictureNamingSeveralShowsOffersTheOthersToo() {
        let app = openCamera(seeing: "OfflineCameraNames.png")
        app.buttons[AccessibilityID.Search.shutter].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Or One of These").appears(timeout: UITimeout.element))
        app.waitForStillness()

        app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "search.camera.other")).firstMatch.tap()

        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.screen).appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testTheWrongShowIsSetAsideAndTheCameraGoesOn() {
        let app = openCamera(seeing: "OfflineImportPoster.png")

        app.buttons[AccessibilityID.Search.shutter].tapWhenReady()
        app.tapWhenSettled(AccessibilityID.Search.keepLooking)
        // The card slides away over the shutter, and a tap on the way lands on neither.
        XCTAssertTrue(app.buttons[AccessibilityID.Search.keepLooking].disappears())
        app.waitForStillness()
        app.buttons[AccessibilityID.Search.shutter].tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Show Found").appears(timeout: UITimeout.element))
        app.tapWhenSettled(AccessibilityID.Search.keepLooking)
        XCTAssertTrue(app.buttons[AccessibilityID.Search.shutter].appears(timeout: UITimeout.element))
        app.buttons["Close"].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.camera].appears(timeout: UITimeout.element))
    }

    @MainActor
    func testWithNoCameraAPhotoCanBeChosenAndTypingHidesTheButton() {
        let app = openCamera(seeing: nil)
        XCTAssertTrue(app.element(containing: "No Camera Here").appears(timeout: UITimeout.element))
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.cameraPhotos).exists)
        XCTAssertFalse(app.buttons[AccessibilityID.Search.shutter].exists)
        app.buttons["Close"].tap()

        app.searchField().tapAndType("bear")
        XCTAssertTrue(app.buttons[AccessibilityID.Search.camera].disappears(timeout: UITimeout.element))
    }

    // Text over the camera is sized to its card, which the audit reads as text that stops growing; the tour looks at the largest size.
    @MainActor
    func testTheCameraPassesTheAudit() throws {
        let app = openCamera(seeing: "OfflineImportPoster.png")
        XCTAssertTrue(app.buttons[AccessibilityID.Search.shutter].appears(timeout: UITimeout.element))
        try audit(app, skipping: .dynamicType)
        app.buttons[AccessibilityID.Search.shutter].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.openFound].appears(timeout: UITimeout.element))
        app.waitForStillness()
        try audit(app, skipping: .dynamicType)
    }
}
