import XCTest

final class ActivityFilterUITests: XCTestCase {
    override func setUp() async throws {
        continueAfterFailure = false
    }

    @MainActor
    private func openEveryone() -> XCUIApplication {
        let app = UILaunch.activity(scenario: UILaunch.Scenario.watching)
        app.buttons["Everyone"].tapWhenReady()
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").appears(timeout: UITimeout.element))
        return app
    }

    @MainActor
    func testTappingAFaceNarrowsTheFeedAndWatchingToThemAndAllShowsEveryoneAgain() {
        let app = openEveryone()
        let grace = app.element(containing: "Grace Hopper rated Slow Horses")
        let people = app.descendants(matching: .any)[AccessibilityID.Activity.people].firstMatch
        XCTAssertTrue(people.appears(timeout: UITimeout.element))

        people.buttons["Ada Lovelace"].tap()
        XCTAssertTrue(people.buttons["Ada Lovelace"].isSelected)
        XCTAssertTrue(app.element(containing: "Ada Lovelace finished Andor").exists)
        for _ in 0..<UITimeout.shortFeedSwipes where !grace.exists {
            app.swipeUp(velocity: .slow)
        }
        XCTAssertFalse(grace.exists, "only Ada's rows are left, all the way down")

        app.scroll(to: people, up: false)
        people.buttons[AccessibilityID.Activity.everyonePerson].tap()
        app.scroll(toExisting: grace)
    }

    @MainActor
    func testTheGenresMenuNarrowsWhatFriendsAreWatchingAndAllGenresShowsEveryShowAgain() {
        let app = openEveryone()
        app.buttons[AccessibilityID.Activity.seeAllWatching].tap()
        let bar = app.navigationBars["Watching Now"]
        XCTAssertTrue(bar.appears(timeout: UITimeout.element))
        let grace = app.element(containing: "@grace · 5 of 8")
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        let genres = bar.buttons[AccessibilityID.Activity.genres]
        genres.tapWhenReady()
        app.buttons["War & Politics"].tapWhenReady()
        XCTAssertTrue(grace.disappears(timeout: UITimeout.element), "The Bear isn't a war story")
        XCTAssertTrue(app.element(containing: "@ada").exists)

        genres.tapWhenReady()
        app.buttons["All Genres"].tapWhenReady()
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))

        // Friends watch nothing of yours, so your own face leaves the grid empty with a way back.
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", UILaunch.sampleName)).firstMatch.tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Matching Shows").appears(timeout: UITimeout.element))
        app.buttons[AccessibilityID.Activity.clearFilters].tapWhenReady()
        XCTAssertTrue(grace.appears(timeout: UITimeout.element))
    }

    @MainActor
    func testALongPressFollowsAndUnfollowsSomeoneAndComparesWithThem() {
        let app = openEveryone()
        let row = app.element(containing: "Ada Lovelace finished Andor")

        row.press(forDuration: UITimeout.longPress)
        app.buttons["Follow @ada"].tapWhenReady()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Unfollow @ada"].tapWhenReady()
        row.press(forDuration: UITimeout.longPress)
        app.buttons["Compare with @ada"].tapWhenReady()

        XCTAssertTrue(app.descendants(matching: .any)[AccessibilityID.Compare.match].appears(timeout: UITimeout.element))
    }
}
