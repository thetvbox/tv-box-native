import Foundation
import Testing
@testable import TVBoxData
import TVBoxTestSupport

struct URLSessionImageLoaderTests {
    private func load(_ response: StubResponse) async throws -> Data {
        let server = StubServer { _ in response }
        let loader = URLSessionImageLoader(session: server.session)
        return try await loader.data(for: server.url.appending(path: "poster.jpg"))
    }

    @Test func anImageComesBackAsItsBytes() async throws {
        let data = try await load(.json("poster"))
        #expect(data == Data("poster".utf8))
    }

    @Test func aMissingImageAndAServerErrorAreTold() async {
        await #expect(throws: DataError.notFound) { try await load(.empty(status: 404)) }
        await #expect(throws: DataError.requestFailed(status: 500)) { try await load(.empty(status: 500)) }
    }

    @Test func theAppsSessionKeepsImagesOnDiskAndReadsThemFirst() throws {
        let session = URLSessionImageLoader.makeSession()
        let cache = try #require(session.configuration.urlCache)

        #expect(cache.diskCapacity == ImageConstants.diskCapacity)
        #expect(cache.memoryCapacity == 0)
        #expect(session.configuration.requestCachePolicy == .returnCacheDataElseLoad)
        _ = URLSessionImageLoader()
    }

    @Test func aMistypedServiceAddressFailsInsteadOfCrashing() {
        #expect(makeURL("https://api.themoviedb.org/3").host() == "api.themoviedb.org")
        #expect(makeURL("http://[::1").path() == NetworkConstants.unreachablePath)
    }
}
