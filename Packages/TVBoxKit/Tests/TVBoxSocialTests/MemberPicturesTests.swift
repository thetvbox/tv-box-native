import Foundation
import Testing
import TVBoxData
import TVBoxSocial
import TVBoxTestSupport

@MainActor
struct MemberPicturesTests {
    private let backend = FakePictureBackend()
    private let userID = DataFixtures.userID
    private let base = MemberPictures.base(of: URL(filePath: "/project"))

    @Test func peopleShowThePictureTheirRowNamesUntilMoreIsKnown() async throws {
        let pictures = MemberPictures(backend: backend, base: base)
        #expect(pictures.url(of: "ada") == nil)
        #expect(pictures.url(of: "ada", path: "a/1.jpg") == base.appending(path: "a/1.jpg"))

        let rows = [DataFixtures.member(username: "ada", picture: "a/2.jpg"), DataFixtures.member(username: "grace")]
        let members = PicturedMembers(FakeMembersBackend(members: rows), pictures: pictures)
        #expect(try await members.fetchAll().count == 2)

        #expect(pictures.url(of: "ada", path: "a/1.jpg") == base.appending(path: "a/2.jpg"))
        #expect(pictures.url(of: "grace", path: "g/1.jpg") == nil, "taken away since the older row was read")
    }

    @Test func aNewPictureShowsAtOnceAndAnOlderReadDoesNotUndoIt() async {
        let pictures = MemberPictures(backend: backend, base: base)
        let saved = await pictures.save(Data("one".utf8), userID: userID, username: "ada")

        #expect(saved != nil)
        #expect(pictures.url(of: "ada") == saved)
        pictures.learn([DataFixtures.member(username: "ada", picture: "a/old.jpg")])
        #expect(pictures.url(of: "ada") == saved)

        #expect(await pictures.remove(userID: userID, username: "ada"))
        #expect(backend.removals == 1)
        #expect(pictures.url(of: "ada", path: "a/old.jpg") == nil)
        pictures.reset()
        #expect(pictures.url(of: "ada") == nil)
    }

    @Test func aFailedSaveSaysWhyAndKeepsThePicture() async {
        let pictures = MemberPictures(backend: backend, base: base)
        backend.failure = TestError()

        #expect(await pictures.save(Data(), userID: userID, username: "ada") == nil)
        #expect(pictures.errorMessage != nil)
        #expect(!(await pictures.remove(userID: userID, username: "ada")))
        pictures.dismissError()

        #expect(pictures.errorMessage == nil)
        #expect(!pictures.isSaving)
    }

    @Test func aSecondSaveWaitsItsTurn() async {
        let pictures = MemberPictures(backend: backend, base: base)
        let gate = AsyncGate()
        backend.gate = gate
        let first = Task { await pictures.save(Data("one".utf8), userID: userID, username: "ada") }
        #expect(await eventually { pictures.isSaving })

        #expect(await pictures.save(Data("two".utf8), userID: userID, username: "ada") == nil)
        await gate.open()

        #expect(await first.value != nil)
        #expect(backend.saved.count == 1)
    }
}
