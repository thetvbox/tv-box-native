import Foundation
import Testing
@testable import TVBoxCore

struct InMemoryAuthStorageTests {
    private let value = Data("value".utf8)

    @Test func storedValuesCanBeRetrieved() throws {
        let storage = InMemoryAuthStorage()
        try storage.store(key: "k", value: value)
        #expect(try storage.retrieve(key: "k") == value)
    }

    @Test func missingKeysReturnNil() throws {
        #expect(try InMemoryAuthStorage().retrieve(key: "missing") == nil)
    }

    @Test func removedValuesAreGone() throws {
        let storage = InMemoryAuthStorage()
        try storage.store(key: "k", value: value)
        try storage.remove(key: "k")
        #expect(try storage.retrieve(key: "k") == nil)
    }
}
