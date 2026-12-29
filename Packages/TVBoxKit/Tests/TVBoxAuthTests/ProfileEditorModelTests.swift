import Foundation
import Supabase
import Testing
@testable import TVBoxAuth
import TVBoxCore
import TVBoxOnboarding
import TVBoxTestSupport

@MainActor
struct ProfileEditorModelTests {
    private final class Saved {
        var users: [AppUser] = []
    }

    private let user = AppUser.sample(firstName: "Jordan", lastName: "Lee")
    private let backend = FakeProfileBackend()
    private let account = FakeAuthBackend()

    private func makeModel(saved: Saved = Saved()) -> ProfileEditorModel {
        let check = UsernameCheck(backend: account, debounce: .zero, digit: { 7 })
        return ProfileEditorModel(user: user, backend: backend, check: check) { saved.users.append($0) }
    }

    @Test func thePageStartsAsTheProfileIsWithNothingToSave() async {
        let model = makeModel()
        #expect([model.first, model.last, model.display, model.username] == ["Jordan", "Lee", "", user.username])
        model.first = " Jordan "
        #expect(!model.canSave, "a space around a name changes nothing")
        #expect(!model.isChanged)
        #expect(await !model.save())
        #expect(backend.savedNames.isEmpty)
    }

    @Test func changedNamesAreSavedTogetherAndHandedBack() async {
        let saved = Saved()
        let model = makeModel(saved: saved)
        model.last = ""
        model.display = "JL"

        #expect(await model.save())

        #expect(backend.savedNames == [ProfileNames(first: "Jordan", last: nil, display: "JL")])
        #expect(backend.savedUsernames == [nil], "a username that stayed the same isn't sent")
        #expect(saved.users.first?.lastName == nil)
        #expect(saved.users.first?.nameForDisplay == "JL")
        #expect(saved.users.first?.username == user.username)
    }

    @Test func aFreeUsernameIsShownAsTypedAndSaved() async {
        let saved = Saved()
        let model = makeModel(saved: saved)
        model.username = "jordan_lee"
        #expect(model.preview.username == "jordan_lee")
        await model.checkUsername()
        #expect(model.availability == .available)

        #expect(await model.save())

        #expect(backend.savedUsernames == ["jordan_lee"])
        #expect(saved.users.first?.username == "jordan_lee")
    }

    @Test func aUsernameThatCannotBeUsedIsNeitherShownNorSaved() async {
        let model = makeModel()
        model.username = "a!"
        await model.checkUsername()
        #expect(model.availability == .invalid)
        #expect(model.preview.username == user.username)
        #expect(!model.canSave)

        account.takenUsernames = ["ada"]
        model.username = "ada"
        await model.checkUsername()
        #expect(model.availability == .taken)
        #expect(!model.canSave)
        model.takeAlternative()
        await model.checkUsername()
        #expect(model.username == "ada77")
        #expect(model.canSave)
        model.takeAlternative()
        #expect(model.username == "ada77", "nothing is offered for a free one")
    }

    @Test func goingBackToYourOwnUsernameOrItsCapitalsNeedsNoCheck() async {
        let model = makeModel()
        model.username = "x"
        await model.checkUsername()
        model.username = user.username
        await model.checkUsername()
        #expect(model.availability == .idle)
        model.username = user.username.uppercased()
        await model.checkUsername()
        #expect(model.availability == .idle)
        #expect(model.canSave)
        #expect(account.checkedUsernames.isEmpty)
    }

    @Test func aUsernameThatCouldNotBeCheckedSaysWhyAndIsLeftToTheDatabase() async {
        let model = makeModel()
        account.availabilityError = URLError(.notConnectedToInternet)
        model.username = "ada"
        await model.checkUsername()
        #expect(model.checkError == "You're offline. Check your connection and try again.")
        #expect(model.canSave)
    }

    @Test func aFailedSaveKeepsWhatWasTypedAndSaysWhy() async {
        let saved = Saved()
        let model = makeModel(saved: saved)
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
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func aRefusedUsernameSaysWhatIsWrongWithIt() async {
        let model = makeModel()
        model.username = "ada"
        let reasons: [(any Error, String)] = [
            (PostgrestError(code: "53400", message: "a lot"), "You've changed your username a lot today. Try again tomorrow."),
            (PostgrestError(code: "23514", message: SupabaseSchema.objectionableText), "That name or username isn't allowed. Try another."),
            (TestError(), "Couldn't save your profile. Try again."),
            (PostgrestError(code: "23505", message: "duplicate key"), "That username is taken. Try another.")
        ]
        for (error, message) in reasons {
            backend.failure = error
            #expect(await !model.save())
            #expect(model.errorMessage == message)
        }
        #expect(model.availability == .taken, "someone took it first")
        #expect(!model.canSave)
    }

    @Test func whatIsSavedShowsEverywhereAtOnce() async {
        account.resolution = .account(user)
        let auth = AuthModel(backend: account)
        await auth.resolveAccount()
        let saved = Saved()
        let model = auth.makeProfileEditor(for: user, backend: backend) { saved.users.append($0) }
        model.first = "Ada"

        #expect(await model.save())

        #expect(saved.users.map(\.firstName) == ["Ada"])
        #expect(auth.phase == .ready(model.preview))
    }
}
