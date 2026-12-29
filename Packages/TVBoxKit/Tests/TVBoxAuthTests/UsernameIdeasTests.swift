import Testing
@testable import TVBoxAuth

struct UsernameIdeasTests {
    private func ideas(_ name: String) -> [String] {
        UsernameIdeas.ideas(for: name, digit: { 7 })
    }

    @Test func aNameIsTriedAloneThenWithALongerAndLongerNumber() {
        #expect(ideas("Jordan") == ["jordan", "jordan77", "jordan777", "jordan7777"])
    }

    @Test func accentsSpacesAndOtherAlphabetsBecomePlainLetters() {
        #expect(ideas("José Luis").first == "joseluis")
        #expect(ideas("Анна").first == "anna")
        #expect(ideas("free_name").first == "free_name")
    }

    @Test func aNameTooShortForAUsernameOnlyComesWithANumber() {
        #expect(ideas("Al") == ["al77", "al777", "al7777"])
    }

    @Test func aLongNameLeavesRoomForItsNumber() {
        #expect(ideas(String(repeating: "a", count: 40)).allSatisfy(AuthConstants.isValidUsername))
    }

    @Test func aNameWithNoLettersHasNoIdeas() {
        #expect(ideas("🎬").isEmpty)
    }

    @Test func aRandomDigitIsOneDigit() {
        #expect((0..<50).allSatisfy { _ in (0...9).contains(UsernameIdeas.randomDigit()) })
    }
}
