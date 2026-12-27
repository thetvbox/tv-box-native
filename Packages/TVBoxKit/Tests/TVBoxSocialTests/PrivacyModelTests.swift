import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct PrivacyModelTests {
    private let backend = FakePrivacyBackend()

    private func makeModel() -> PrivacyModel {
        PrivacyModel(backend: backend, userID: DataFixtures.userID)
    }

    @Test func everyoneStartsPrivateAndFindable() {
        #expect(makeModel().privacy == MemberPrivacy(isOpen: false, isFindable: true))
    }

    @Test func choicesAreReadThenSavedAsTheyreMade() async {
        backend.privacy = MemberPrivacy(isOpen: true, isFindable: true)
        let model = makeModel()
        await model.load()
        #expect(model.phase == .loaded)
        #expect(model.privacy.isOpen)

        await model.change { $0.isOpen = false }
        await model.change { $0.isOpen = false }
        #expect(backend.saved == [MemberPrivacy(isOpen: false, isFindable: true)])
        await model.load()
        #expect(!model.privacy.isOpen)
    }

    @Test func aChoiceThatDoesntSaveGoesBack() async {
        let model = makeModel()
        await model.load()
        backend.failure = TestError()

        await model.change { $0.isFindable = false }
        #expect(model.privacy.isFindable)
        #expect(model.errorMessage != nil)
        model.dismissError()
        #expect(model.errorMessage == nil)
    }

    @Test func aFailedReadSaysWhyAndACancelledOneStartsOver() async {
        backend.failure = TestError()
        let model = makeModel()
        await model.load()
        #expect(model.phase == .failed)

        backend.failure = CancellationError()
        await model.load()
        #expect(model.phase == .idle)
        #expect(model.errorMessage == nil)
    }
}
