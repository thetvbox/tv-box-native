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
}
