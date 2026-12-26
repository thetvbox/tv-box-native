import Foundation
import Supabase
import Testing
import TVBoxCore
@testable import TVBoxOnboarding
import TVBoxTestSupport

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

@MainActor
struct ProfileNamesModelTests {
    private final class Saved {
        var users: [AppUser] = []
    }

    private let user = AppUser.sample(firstName: "Jordan", lastName: "Lee")

    private func makeModel(backend: FakeProfileBackend, saved: Saved = Saved()) -> ProfileNamesModel {
        ProfileNamesModel(user: user, backend: backend) { saved.users.append($0) }
    }

    @Test func thePageStartsWithTheNamesThereAreAndNothingToSave() async {
        let backend = FakeProfileBackend()
        let model = makeModel(backend: backend)
        #expect([model.first, model.last, model.display] == ["Jordan", "Lee", ""])
        model.first = " Jordan "
        #expect(!model.canSave, "a space around a name changes nothing")
        #expect(await !model.save())
        #expect(backend.savedNames.isEmpty)
    }

    @Test func changedNamesAreSavedTogetherAndHandedBack() async {
        let backend = FakeProfileBackend(), saved = Saved()
        let model = makeModel(backend: backend, saved: saved)
        model.last = ""
        model.display = "JL"

        #expect(await model.save())

        #expect(backend.savedNames == [ProfileNames(first: "Jordan", last: nil, display: "JL")])
        #expect(saved.users.first?.lastName == nil)
        #expect(saved.users.first?.nameForDisplay == "JL")
        #expect(saved.users.first?.username == user.username)
    }

    @Test func aFailedSaveKeepsWhatWasTypedAndSaysWhy() async {
        let backend = FakeProfileBackend(), saved = Saved()
        let model = makeModel(backend: backend, saved: saved)
        model.display = "JL"
        let reasons: [(any Error, String)] = [
            (TestError(), "Couldn't save your profile. Try again."),
            (URLError(.notConnectedToInternet), "You're offline. Check your connection and try again."),
            (PostgrestError(code: "23514", message: SupabaseSchema.objectionableText), "That name isn't allowed. Try another."),
            (BackendError.server("Saving isn't set up yet."), "Saving isn't set up yet.")
        ]
        for (error, message) in reasons {
            backend.failure = error
            #expect(await !model.save())
            #expect(model.errorMessage == message)
        }
        #expect(model.display == "JL")
        #expect(saved.users.isEmpty)
    }
}
