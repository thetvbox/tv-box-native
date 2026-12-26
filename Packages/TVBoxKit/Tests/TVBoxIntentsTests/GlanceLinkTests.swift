import Foundation
import Testing
@testable import TVBoxIntents

struct GlanceLinkTests {
    @Test func aShowLinkRoundTripsAndOtherLinksAreIgnored() throws {
        let show = IntentFixtures.severance.show
        let link = try #require(GlanceLink.url(for: show))

        #expect(GlanceLink.show(from: link) == show)
        #expect(GlanceLink.show(from: try #require(URL(string: "https://example.com/show?id=1"))) == nil)
        #expect(GlanceLink.show(from: try #require(URL(string: "tvbox://show?name=Lost"))) == nil)
    }
}
