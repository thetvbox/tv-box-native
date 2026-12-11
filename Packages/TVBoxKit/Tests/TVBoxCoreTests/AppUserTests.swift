import Foundation
import Testing
import TVBoxTestSupport
@testable import TVBoxCore

struct AppUserTests {
    @Test func displayNameWinsOverFirstNameAndUsername() {
        var user = AppUser.sample()
        user.displayName = "TK"
        #expect(user.nameForDisplay == "TK")
    }

    @Test func firstNameIsUsedWithoutADisplayName() {
        #expect(AppUser.sample().nameForDisplay == "Jordan")
    }

    @Test func aBlankDisplayNameCountsAsMissing() {
        var user = AppUser.sample()
        user.displayName = "   "
        #expect(user.nameForDisplay == "Jordan")
        user.displayName = ""
        #expect(user.nameForDisplay == "Jordan")
    }

    @Test func aBlankFirstNameFallsBackToTheUsername() {
        #expect(AppUser.sample(firstName: " ").nameForDisplay == "jordan")
    }

    @Test func usernameIsTheLastResort() {
        #expect(AppUser.sample(firstName: nil).nameForDisplay == "jordan")
    }

    @Test func decodesTheDatabaseColumnNames() throws {
        let json = """
        {"id":"\(UUID().uuidString)","email":"a@b.co","username":"ab","first_name":"A","last_name":"B",
        "preferred_name":"AB","avatar_path":null,"created_at":"2026-10-24T00:00:00Z","profile_completed_at":null}
        """
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let user = try decoder.decode(AppUser.self, from: Data(json.utf8))
        #expect(user.displayName == "AB")
        #expect(user.profileCompletedAt == nil)
    }
}
