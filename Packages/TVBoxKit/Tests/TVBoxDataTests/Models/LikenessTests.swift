import Testing
@testable import TVBoxData

struct LikenessTests {
    @Test func likenessCountsTheEditsBetweenTwoNames() {
        #expect(Likeness.share(of: "", and: "") == 0)
        #expect(Likeness.share(of: "dark", and: "dark") == 1)
        #expect(Likeness.share(of: "severence", and: "severance") > 0.85)
        #expect(Likeness.share(of: "dark", and: "lost") < 0.3)
    }
}
