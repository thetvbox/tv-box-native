import Foundation
import Testing
import TVBoxCore
@testable import TVBoxOnboarding

struct ProfileNamesTests {
    @Test func namesAreTrimmedAndBlankOnesCountAsNotGiven() {
        let names = ProfileNames(first: "  Ada ", last: "   ", display: nil)
        #expect(names.first == "Ada")
        #expect(names.last == nil)
        #expect(names.display == nil)
        #expect(names.full == "Ada")
        #expect(ProfileNames(first: "Ada", last: "Lovelace").full == "Ada Lovelace")
        #expect(ProfileNames.none.full == nil)
    }

    @Test func aLongNameIsCutOffAtItsLimitWithNoSpaceLeftBehind() {
        let stem = String(repeating: "d", count: OnboardingConstants.maxDisplayNameLength - 1)
        let names = ProfileNames(first: String(repeating: "a", count: 80), last: nil, display: stem + " tail")
        #expect(names.first?.count == OnboardingConstants.maxNameLength)
        #expect(names.display == stem)
    }
}
