import Testing
import TVBoxCore

struct InitialsTests {
    @Test(arguments: [
        (["Jordan", "Lee"], "JL"),
        (["Ada", nil], "A"),
        ([nil, "likesmovies"], "L"),
        (["likesmovies", nil], "L"),
        (["  ", ""], "V"),
        ([nil, nil], "V"),
        (["Mary Ann", "van der Berg"], "MV"),
        (["🍿 Pat", nil], "🍿")
    ] as [([String?], String)])
    func neverMoreThanTwoLettersWhateverTheNames(names: [String?], expected: String) {
        let initials = Initials.of(first: names[0], last: names[1], username: "vidyaa")
        #expect(initials.count <= 2)
        #expect(initials.first == expected.first)
    }
}
