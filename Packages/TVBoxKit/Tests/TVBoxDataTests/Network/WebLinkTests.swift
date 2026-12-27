import Foundation
import Testing
import TVBoxData

struct WebLinkTests {
    @Test func linksPointAtTheWebAppsPages() throws {
        let listID = try #require(UUID(uuidString: "6F9619FF-8B86-D011-B42D-00C04FC964FF"))

        #expect(WebLink.show(7)?.absoluteString == "https://thetvbox.github.io/#/show/7")
        #expect(WebLink.profile("ada")?.absoluteString == "https://thetvbox.github.io/#/u/ada")
        #expect(WebLink.list(listID, owner: "ada")?.absoluteString == "https://thetvbox.github.io/#/u/ada/lists/\(listID.uuidString)")
    }

    @Test func aSharedLinkSaysWhichPageItOpens() {
        #expect(WebLink.show(7).flatMap(WebLink.init) == .showPage(7))
        #expect(WebLink.profile("ada").flatMap(WebLink.init) == .profilePage(username: "ada"))
        #expect(WebLink.list(UUID(), owner: "ada").flatMap(WebLink.init) == nil)
        for other in ["https://thetvbox.github.io/", "https://thetvbox.github.io/#/show/x", "https://thetvbox.github.io/#/privacy/now",
                      "https://example.com/#/u/ada", "tvbox://show?id=7"] {
            #expect(URL(string: other).flatMap(WebLink.init) == nil, "\(other)")
        }
    }
}
