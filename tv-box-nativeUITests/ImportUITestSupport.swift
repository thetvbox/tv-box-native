import XCTest

extension XCUIApplication {
    /// Settings' Import, with the Files picker answered by a bundled file, such as `OfflineImportNotes.txt`.
    @MainActor
    static func openImport(file: String?, _ extraArguments: [String] = []) -> XCUIApplication {
        let picked = file.map { ["-uitest-import-file", $0] } ?? []
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready, extraArguments: picked + extraArguments)
        app.waitForHome()
        app.openSettings()
        let open = app.buttons[AccessibilityID.ImportHistory.open]
        app.scroll(to: open)
        open.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.ImportHistory.chooseFile].appears(timeout: UITimeout.element))
        return app
    }

    /// Any element by its identifier, whatever kind it is.
    @MainActor
    func anyElement(_ id: String) -> XCUIElement {
        descendants(matching: .any)[id].firstMatch
    }

    /// Picks the bundled file and waits for the review.
    @MainActor
    func importChosenFile() -> XCUIElement {
        buttons[AccessibilityID.ImportHistory.chooseFile].tap()
        let summary = anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.element))
        return summary
    }

    /// Picks from a menu once it has finished opening, since a tap before then is lost.
    @MainActor
    func choose(_ title: String, from menu: XCUIElement) {
        menu.tapWhenReady()
        XCTAssertTrue(buttons[title].appears(timeout: UITimeout.element))
        waitForStillness()
        buttons[title].tap()
    }

    /// Imports, answering the date question as asked when some episodes have no date.
    @MainActor
    func saveImport(answering answer: String? = nil) {
        buttons[AccessibilityID.ImportHistory.save].tapWhenReady()
        if let answer { buttons[answer].tapWhenReady() }
    }
}
