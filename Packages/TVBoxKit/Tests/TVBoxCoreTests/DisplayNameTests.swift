import Testing
import TVBoxCore

struct DisplayNameTests {
    @Test func theDisplayNameComesFirstThenTheFirstNameThenTheUsername() {
        #expect(DisplayName.choose(display: " Countess ", first: "Ada", username: "ada") == "Countess")
        #expect(DisplayName.choose(display: "  ", first: "Ada", username: "ada") == "Ada")
        #expect(DisplayName.choose(display: nil, first: nil, username: "ada") == "ada")
    }

    @Test func aStoredNameNeverExceedsItsLimit() {
        #expect("  Ada Lovelace ".trimmed(to: 4) == "Ada")
    }
}
