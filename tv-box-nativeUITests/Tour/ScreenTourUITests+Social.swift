import XCTest

extension ScreenTourUITests {
    @MainActor
    func testStartingAShow() {
        let app = launch(UILaunch.Scenario.ready)
        app.waitForHome()
        app.openShow()
        capture(app, "19a-show-new")
        app.buttons[AccessibilityID.ShowDetail.start].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.ShowDetail.markNextUp).appears(timeout: UITimeout.element))
        capture(app, "19b-show-started")
    }

    /// Picks for You and its Tune sheet, then searches in plain words: one the app reads itself and one Apple Intelligence works out.
    @MainActor
    func testPicksAndPlainWords() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.intelligence])
        app.waitForHome()
        app.openSearch()
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.picks).appears())
        capture(app, "47a-search-picks")
        app.buttons[AccessibilityID.Search.tunePicks].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Choice.preview).appears())
        capture(app, "47b-search-tune")
        app.button(startingWith: "More ").tapWhenReady()
        let less = app.buttons["Less Comedy"]
        app.scroll(to: less)
        less.tap()
        capture(app, "47b2-search-tuned")
        let genres = app.buttons[AccessibilityID.Search.allGenres]
        app.scroll(to: genres)
        genres.tap()
        capture(app, "47b3-search-tune-genres")
        let services = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "choice.service.")).firstMatch
        app.scroll(to: services)
        services.tap()
        app.scroll(to: app.buttons[AccessibilityID.Search.picksBasedOn].firstMatch)
        capture(app, "47c-search-tune-all")
        app.navigationBars["Tune Picks"].buttons["Done"].tap()
        let field = app.searchFields.firstMatch
        field.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.example(0)].appears())
        capture(app, "47d-search-suggestions")
        field.tapAndType("horror")
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.titles).appears())
        capture(app, "47e-search-understood")
        field.clearAndTypeText("something to unwind with")
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.thinking).appears())
        capture(app, "47f-search-thinking")
        XCTAssertTrue(app.buttons["Remove Drama"].appears(timeout: UITimeout.element))
        capture(app, "47g-search-intelligence")
        capturePeople(app)
    }

    /// A face while a name is typed, the person's shows, and shows a description could mean.
    @MainActor
    private func capturePeople(_ app: XCUIApplication) {
        let field = app.searchFields.firstMatch
        field.clearAndTypeText("nora")
        XCTAssertTrue(app.buttons[AccessibilityID.Search.person(ShowID.noraVale)].appears(timeout: UITimeout.element))
        capture(app, "47h-search-people")
        field.clearAndTypeText("nora vale shows")
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.personHeader).appears(timeout: UITimeout.element))
        capture(app, "47i-search-person")
        field.clearAndTypeText("the one with the office elevator")
        XCTAssertTrue(app.anyElement(AccessibilityID.Search.guesses).appears(timeout: UITimeout.element))
        capture(app, "47j-search-described")
    }

    /// Search's camera: looking, the show it found, and nothing found.
    @MainActor
    func testSearchCamera() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.camera, "OfflineImportPoster.png"])
        app.waitForHome()
        app.openSearch()
        app.buttons[AccessibilityID.Search.camera].tapWhenReady()
        let shutter = app.buttons[AccessibilityID.Search.shutter]
        XCTAssertTrue(shutter.appears(timeout: UITimeout.element))
        capture(app, "49a-camera")
        shutter.tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Search.openFound].appears(timeout: UITimeout.element))
        capture(app, "49b-camera-found")
        app.buttons[AccessibilityID.Search.keepLooking].tap()
        shutter.tapWhenReady()
        XCTAssertTrue(app.element(containing: "No Show Found").appears(timeout: UITimeout.element))
        capture(app, "49c-camera-nothing")
    }

    /// What the shrunk tab bar shows on each tab and on pages opened from it, since its labels are gone by then.
    @MainActor
    func testShrunkTabBar() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        for (index, tab) in ["Home", "Friends", "Profile"].enumerated() {
            app.openTab(tab)
            app.waitForStillness()
            app.swipeUp(velocity: .slow)
            capture(app, "70\(index)-shrunk-\(tab.lowercased())")
            app.swipeDown(velocity: .fast)
        }
        app.openSearch()
        app.waitForStillness()
        app.swipeUp(velocity: .slow)
        capture(app, "703-shrunk-search-after-profile")
        app.swipeDown(velocity: .fast)
        app.openShow()
        app.swipeUp(velocity: .slow)
        capture(app, "704-shrunk-show-from-search")
    }

    /// Watch Time with several years: this year as it opens, then all of them, and the ratings page with what is left to rate.
    @MainActor
    func testWatchTimeYears() {
        let app = UILaunch.profile(scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.watchYears] + style)
        let topShow = app.buttons[AccessibilityID.Profile.watchTimeTopShow]
        app.scroll(to: topShow)
        capture(app, "48a-watch-time")
        app.buttons[AccessibilityID.Profile.watchTimePeriod].tapWhenReady()
        app.buttons["All Time"].tapWhenReady()
        capture(app, "48b-watch-time-all")
        app.buttons[AccessibilityID.Profile.library("ratings")].tapWhenReady()
        XCTAssertTrue(app.anyElement(AccessibilityID.Profile.ratingsPage).appears())
        capture(app, "48c-ratings-to-rate")
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Rate '")).firstMatch.tapWhenReady()
        let stars = app.anyElement(AccessibilityID.Profile.ratingStars)
        XCTAssertTrue(stars.appears())
        capture(app, "48h-rate-show")
        stars.coordinate(withNormalizedOffset: CGVector(dx: 0.79, dy: 0.5)).tap()
        capture(app, "48i-rate-show-picked")
    }

    /// Choosing a profile picture: as it opens, a photo being fitted, an emoji on its colour, then the new picture on Profile.
    @MainActor
    func testProfilePicture() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.friends, UITestArgument.picture, UITestArgument.pictures])
        app.waitForHome()
        app.openEditProfile()
        app.buttons[AccessibilityID.Picture.change].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.photos].appears())
        capture(app, "49a-picture")
        app.buttons[AccessibilityID.Picture.photos].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Picture.stage).appears())
        capture(app, "49b-picture-photo")
        app.buttons[AccessibilityID.Picture.save].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Picture.photos].disappears())
        app.waitForStillness()
        capture(app, "49c-edit-profile-pictured")
        app.buttons[AccessibilityID.Picture.change].tapWhenReady()
        app.buttons[AccessibilityID.Picture.memoji].tapWhenReady()
        app.waitForStillness()
        capture(app, "49d-picture-keyboard")
        // The audit puts the keyboard away.
        app.buttons[AccessibilityID.Picture.memoji].tapWhenReady()
        XCTAssertTrue(app.keyboards.firstMatch.appears())
        app.typeText("🍿")
        XCTAssertTrue(app.anyElement(AccessibilityID.Picture.stage).appears())
        capture(app, "49e-picture-emoji")
        app.buttons["Close"].firstMatch.tap()
        app.buttons[AccessibilityID.EditProfile.cancel].tapWhenReady()
        app.buttons["Close"].firstMatch.tapWhenReady()
        app.openTab("Friends")
        app.waitForStillness()
        capture(app, "49f-activity-pictures")
    }

    /// Year in Review out of its season: no card on Profile, a row in Watch Time, and a row in Settings.
    @MainActor
    func testYearInReviewOutOfSeason() {
        let app = UILaunch.profile(
            scenario: UILaunch.Scenario.watching, extraArguments: [UITestArgument.fullYear] + RecapSeed.june + style
        )
        capture(app, "48d-profile-in-june")
        app.scroll(to: app.buttons[AccessibilityID.Profile.watchTimeReview])
        capture(app, "48e-watch-time-review")
        app.openSettings()
        app.waitForStillness()
        app.scroll(to: app.buttons[AccessibilityID.Settings.yearInReview])
        capture(app, "48f-settings-review")
    }

    /// Reactions under friends' entries and the palette in a row's menu.
    @MainActor
    func testReactions() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.friends])
        app.waitForHome()
        app.openTab("Friends")
        XCTAssertTrue(app.buttons["Fire, 1 reaction"].appears())
        capture(app, "48a-activity-reactions")
        let row = app.element(containing: "Grace Hopper rated Slow Horses")
        app.scroll(toExisting: row)
        row.press(forDuration: UITimeout.longPress)
        XCTAssertTrue(app.buttons["Love"].appears())
        capture(app, "48b-activity-react-menu")
        app.buttons["Love"].tap()
    }

    /// A list's shows with grab handles, ready to be put in order.
    @MainActor
    func testListOrder() {
        let app = launch(UILaunch.Scenario.watching)
        app.waitForHome()
        app.openTab("Profile")
        XCTAssertTrue(app.buttons[AccessibilityID.Profile.followers].appears())
        app.openProfileList("Weekend Binges")
        app.chooseFromOverflowMenu("Reorder Shows")
        XCTAssertTrue(app.anyElement(AccessibilityID.ListDetail.reorderSheet).appears())
        capture(app, "48c-list-reorder")
    }

    /// Finding people, your code, someone private, and answering requests.
    @MainActor
    func testFindingPeople() {
        let app = launch(UILaunch.Scenario.watching, [UITestArgument.requests, UITestArgument.pictures])
        app.waitForHome()
        app.openTab("Friends")
        XCTAssertTrue(app.buttons[AccessibilityID.Members.requests].appears())
        capture(app, "50a-activity-requests")
        app.buttons[AccessibilityID.Members.requests].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.accept("katherine")].appears())
        capture(app, "50c-requests")
        app.buttons[AccessibilityID.Members.accept("katherine")].tap()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.follow("katherine")].appears())
        capture(app, "50d-request-accepted")
        app.goBack()
        app.buttons[AccessibilityID.Activity.findPeople].tapWhenReady()
        XCTAssertTrue(app.buttons[AccessibilityID.Members.invite].appears())
        capture(app, "50e-find-people")
        app.buttons[AccessibilityID.Members.invite].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.Members.code).appears())
        capture(app, "50f-invite")
        app.buttons["Close"].tap()
        app.findPerson("linus")
        capture(app, "50g-found")
        app.buttons[AccessibilityID.Members.row("linus")].tap()
        XCTAssertTrue(app.anyElement(AccessibilityID.MemberProfile.locked).appears())
        capture(app, "50h-private-profile")
        app.openSharingSettings()
        XCTAssertTrue(app.buttons[AccessibilityID.Settings.approvedOnly].appears())
        capture(app, "50i-sharing")
    }
}
