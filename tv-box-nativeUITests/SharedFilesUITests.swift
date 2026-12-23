import XCTest

/// Files and photos other apps share with TV Box, which open straight into Import.
final class SharedFilesUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    /// Writes notes where the app can read them, as iOS leaves a copy of a shared file.
    private func sharedFile(_ name: String, holding text: String) throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appending(path: "Inbox")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let file = folder.appending(path: name)
        try text.write(to: file, atomically: true, encoding: .utf8)
        return file
    }

    @MainActor
    func testAFileSharedWhileSettingsIsOpenIsReadAtOnce() throws {
        let app = UILaunch.app(scenario: UILaunch.Scenario.ready)
        app.waitForHome()
        app.openSettings()
        app.open(try sharedFile("shows.txt", holding: "Severance S1E1-3\nAndor S1E1"))

        let summary = app.anyElement(AccessibilityID.ImportHistory.summary)
        XCTAssertTrue(summary.appears(timeout: UITimeout.element))
        XCTAssertTrue(summary.label.hasPrefix("4 episodes from 2 shows"))
    }
}
