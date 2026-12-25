import XCTest

/// Import's pages under Apple's accessibility audit: a poster's show, the review of several, and finding one by name.
final class ImportAuditUITests: XCTestCase {
    private let poster = "OfflineImportPoster.png"
    private let notes = "OfflineImportNotes.txt"

    override func setUp() async throws {
        continueAfterFailure = false
    }

    // A sheet draws a little smaller, which the audit reads as clipped, as in the other sheets' audits.
    @MainActor
    func testAPostersShowPassesTheAudit() throws {
        let app = openPoster()
        try audit(app, skipping: [.dynamicType, .textClipped])
        app.buttons[AccessibilityID.ImportHistory.allSeasons].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.save].appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    func testAPostersShowPassesTheAuditInDarkModeAtTheLargestTextSize() throws {
        let app = openPoster(UILaunch.darkModeArguments + UILaunch.largestTextArguments)
        try audit(app, skipping: .textClipped, under: app.buttons[AccessibilityID.ImportHistory.saveForLater])
    }

    @MainActor
    func testTheReviewPassesTheAudit() throws {
        let app = XCUIApplication.openImport(file: notes)
        _ = app.importChosenFile()
        try audit(app, skipping: [.dynamicType, .textClipped], under: app.buttons[AccessibilityID.ImportHistory.save])
    }

    @MainActor
    func testTheReviewAndFindingAShowPassTheAuditInDarkMode() throws {
        let app = XCUIApplication.openImport(file: notes, UILaunch.darkModeArguments)
        _ = app.importChosenFile()
        try audit(app, skipping: [.dynamicType, .textClipped], under: app.buttons[AccessibilityID.ImportHistory.save])
        let another = app.buttons[AccessibilityID.ImportHistory.addAnother]
        app.swipeUp()
        app.scroll(to: another)
        another.tap()
        app.searchField().tapAndType("Slow")
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.result(ShowID.slowHorses)].appears(timeout: UITimeout.element))
        try audit(app, skipping: [.dynamicType, .textClipped])
    }

    @MainActor
    private func openPoster(_ arguments: [String] = []) -> XCUIApplication {
        let app = XCUIApplication.openImport(file: poster, arguments)
        app.buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        XCTAssertTrue(app.staticTexts[AccessibilityID.ImportHistory.showcaseTitle].appears(timeout: UITimeout.element))
        return app
    }
}
