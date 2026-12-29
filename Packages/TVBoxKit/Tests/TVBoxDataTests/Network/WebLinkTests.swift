import Foundation
import Testing
import TVBoxData

struct WebLinkTests {
    @Test func linksPointAtPagesWithAPreviewThatOpenInTheApp() throws {
        let listID = try #require(UUID(uuidString: "6F9619FF-8B86-D011-B42D-00C04FC964FF"))

        #expect(WebLink.show(7)?.absoluteString == "https://thetvbox.github.io/show/7/#/show/7")
        #expect(WebLink.profile("ada")?.absoluteString == "https://thetvbox.github.io/u/#/u/ada")
        #expect(WebLink.list(listID, owner: "ada")?.absoluteString
            == "https://thetvbox.github.io/list/#/u/ada/lists/\(listID.uuidString)")
    }

    @Test func aSharedLinkSaysWhichPageItOpens() {
        #expect(WebLink.show(7).flatMap(WebLink.init) == .showPage(7))
        #expect(WebLink.profile("ada").flatMap(WebLink.init) == .profilePage(username: "ada"))
        #expect(WebLink.list(UUID(), owner: "ada").flatMap(WebLink.init) == nil)
        for other in ["https://thetvbox.github.io/", "https://thetvbox.github.io/#/show/x", "https://thetvbox.github.io/#/privacy/now",
                      "https://thetvbox.github.io/u/", "https://example.com/#/u/ada", "tvbox://show?id=7", "tvbox://profile",
                      "tvbox://profile?username="] {
            #expect(URL(string: other).flatMap(WebLink.init) == nil, "\(other)")
        }
    }

    @Test(arguments: ["https://thetvbox.github.io/#/u/ada", "tvbox://profile?username=ada"])
    func linksFromBeforeAndTheWebsitesButtonOpenAProfileToo(link: String) {
        #expect(URL(string: link).flatMap(WebLink.init) == .profilePage(username: "ada"))
    }

    @Test func aShowsLinkThatLostItsEndStillOpensIt() {
        #expect(URL(string: "https://thetvbox.github.io/show/7/").flatMap(WebLink.init) == .showPage(7))
    }

    @Test func aLinkIsFoundInsideACopiedMessage() {
        let message = "Follow me on TV Box, or see https://example.com. https://thetvbox.github.io/u/#/u/ada_l"
        #expect(WebLink(in: message) == .profilePage(username: "ada_l"))
        #expect(WebLink(in: "Follow me on TV Box") == nil)
        #expect(WebLink(in: "https://example.com/u/ada") == nil)
    }
}
