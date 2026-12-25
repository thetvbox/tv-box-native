import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

@MainActor
struct SupabasePictureBackendTests {
    private let userID = DataFixtures.userID
    private var folder: String { userID.uuidString.lowercased() }
    private let picture = Data("jpeg".utf8)

    /// Answers for the bucket and the member's row, failing whatever `broken` names.
    private func makeServer(broken: String? = nil, updates: Int = 1) -> StubServer {
        let row = #"{"id":"\#(userID.uuidString)"}"#
        return StubServer { request in
            let call = "\(request.method) \(request.path)"
            if let broken, call.hasPrefix(broken) { return .json(#"{"message":"No"}"#, status: 500) }
            if request.path == "/rest/v1/users" { return .json("[\(Array(repeating: row, count: updates).joined(separator: ","))]") }
            if request.path.hasPrefix("/storage/v1/object/list") { return .json(#"[{"name":"old.jpg"}]"#) }
            if request.method == "DELETE" { return .json("[]") }
            return .json(#"{"Key":"avatars/new","Id":"\#(UUID().uuidString)"}"#)
        }
    }

    @Test func aPictureGoesInTheMembersFolderAndTheOldOneIsDeleted() async throws {
        let server = makeServer()

        let path = try await SupabasePictureBackend(client: server.makeClient()).save(picture, userID: userID)

        #expect(path.hasPrefix("\(folder)/"))
        #expect(path.hasSuffix(".jpg"))
        #expect(server.requests.first?.path == "/storage/v1/object/avatars/\(path)")
        let update = try #require(server.requests(forPath: "/rest/v1/users").first)
        #expect(update.body.contains(path) || update.body.contains(path.replacing("/", with: #"\/"#)))
        #expect(update.query.contains("id=eq.\(userID.uuidString)"))
        let removal = try #require(server.requests.first { $0.method == "DELETE" })
        #expect(removal.body.contains("old.jpg"))
    }

    @Test func takingThePictureAwayClearsTheRowAndTheFolder() async throws {
        let server = makeServer()

        try await SupabasePictureBackend(client: server.makeClient()).remove(userID: userID)

        #expect(server.requests(forPath: "/rest/v1/users").first?.body.contains("null") == true)
        #expect(server.requests.contains { $0.method == "DELETE" })
    }

    @Test func aRowThatCannotBeUpdatedDeletesTheNewPictureAndSaysSo() async {
        let server = makeServer(updates: 0)

        await #expect(throws: DataError.self) {
            _ = try await SupabasePictureBackend(client: server.makeClient()).save(picture, userID: userID)
        }

        #expect(server.requests.contains { $0.method == "DELETE" && !$0.body.contains("old.jpg") })
    }

    @Test func oldPicturesLeftBehindDoNotFailASave() async throws {
        for broken in ["DELETE", "POST /storage/v1/object/list"] {
            let server = makeServer(broken: broken)
            let path = try await SupabasePictureBackend(client: server.makeClient()).save(picture, userID: userID)
            #expect(path.hasPrefix("\(folder)/"))
        }
    }
}
