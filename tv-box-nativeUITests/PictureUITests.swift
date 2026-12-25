import XCTest

final class PictureUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openPicture(_ arguments: [String] = []) -> XCUIApplication {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: ["-uitest-picture"] + arguments)
        app.buttons[AccessibilityID.Picture.change].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.photos].appears(timeout: UITimeout.navigation))
        return app
    }

    @MainActor
    private func stage(_ app: XCUIApplication) -> XCUIElement {
        app.anyElement(AccessibilityID.Picture.stage)
    }

    @MainActor
    private func save(_ app: XCUIApplication) {
        app.buttons[AccessibilityID.Picture.save].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.photos].disappears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testAPhotoIsFittedSavedAndTakenAwayAgain() {
        let app = openPicture()
        XCTAssertFalse(app.buttons[AccessibilityID.Picture.save].isEnabled)
        XCTAssertFalse(app.buttons[AccessibilityID.Picture.initials].exists)

        app.buttons[AccessibilityID.Picture.photos].tap()
        XCTAssertTrue(stage(app).appears(timeout: UITimeout.element))
        stage(app).pinch(withScale: 2, velocity: 2)
        XCTAssertTrue(UIWait.until(UITimeout.element) { stage(app).value as? String != "100%" })
        stage(app).swipeLeft()
        save(app)

        app.buttons[AccessibilityID.Picture.change].tapWhenReady()
        app.buttons[AccessibilityID.Picture.initials].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.initials].disappears(timeout: UITimeout.element))
        save(app)

        app.buttons[AccessibilityID.Picture.change].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.photos].appears(timeout: UITimeout.navigation))
        XCTAssertFalse(app.buttons[AccessibilityID.Picture.initials].exists)
    }

    @MainActor
    func testAnEmojiFromTheKeyboardSitsOnAColour() {
        let app = openPicture()

        app.buttons[AccessibilityID.Picture.memoji].tap()
        XCTAssertTrue(app.keyboards.firstMatch.appears(timeout: UITimeout.navigation))
        app.typeText("a🍿")

        XCTAssertTrue(stage(app).appears(timeout: UITimeout.element))
        app.buttons["Teal"].tapWhenReady()
        XCTAssertTrue(app.buttons["Teal"].isSelected)
        save(app)
    }

    @MainActor
    func testAPictureThatCannotBeSavedSaysSoAndStays() {
        let app = openPicture([UILaunch.failArgument, "save(_:userID:)"])

        app.buttons[AccessibilityID.Picture.photos].tap()
        app.buttons[AccessibilityID.Picture.save].tapWhenReady()

        XCTAssertTrue(app.alerts["Couldn't Save Your Picture"].appears(timeout: UITimeout.element))
        app.alerts.buttons["OK"].tap()
        XCTAssertTrue(stage(app).exists)
    }

    @MainActor
    func testThePictureChangesFromSettingsToo() {
        let app = UILaunch.app(scenario: UILaunch.Scenario.watching)
        app.waitForHome()
        app.openSettings()
        app.waitForStillness()

        app.buttons.matching(identifier: AccessibilityID.Picture.change).allElementsBoundByIndex.first(where: \.isHittable)?.tap()

        XCTAssertTrue(app.buttons[AccessibilityID.Picture.memoji].appears(timeout: UITimeout.navigation))
    }

    @MainActor
    func testChoosingAPicturePassesTheAudit() throws {
        let app = openPicture()
        app.buttons[AccessibilityID.Picture.photos].tap()
        XCTAssertTrue(stage(app).appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testChoosingAPicturePassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        // Its rows wrap whole; the audit calls a second line beside an icon clipped.
        try audit(openPicture(UILaunch.darkModeArguments + UILaunch.largestTextArguments), skipping: .textClipped)
    }
}
