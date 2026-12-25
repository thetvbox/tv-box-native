import Foundation
import TVBoxData

public final class FakeRottenTomatoesPages: RottenTomatoesPages, Sendable {
    private let known: URL?

    public init(page: URL? = nil) {
        known = page
    }

    public func page(wikidataID: String?) async -> URL? {
        known
    }
}
