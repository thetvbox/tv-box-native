import Foundation
import Testing
@testable import TVBoxData

struct ExpiringDiskCacheTests {
    private let payload = Data("hello".utf8)

    @Test func aStoredValueIsReturnedUntilItExpires() {
        let test = TestCache()
        test.cache.store(payload, forKey: "key", timeToLive: 60)

        #expect(test.cache.value(forKey: "key") == payload)

        test.clock.advance(by: 61)
        #expect(test.cache.value(forKey: "key") == nil)
    }

    @Test func anExpiredEntryStaysForAWhileForWhenTheNetworkIsDown() {
        let test = TestCache()
        test.cache.store(payload, forKey: "key", timeToLive: 1)
        test.clock.advance(by: 2)

        #expect(test.cache.value(forKey: "key") == nil)
        #expect(test.cache.staleValue(forKey: "key") == payload)
    }

    @Test func anEntryPastItsGraceIsRemovedFromDisk() throws {
        let test = TestCache()
        test.cache.store(payload, forKey: "key", timeToLive: 1)
        test.clock.advance(by: 2 + NetworkConstants.staleGrace)
        _ = test.cache.value(forKey: "key")

        let files = try FileManager.default.contentsOfDirectory(atPath: test.directory.path)
        #expect(files.isEmpty)
    }

    @Test func anUnknownKeyHasNoValue() {
        let test = TestCache()
        #expect(test.cache.value(forKey: "missing") == nil)
    }

    @Test func differentKeysDoNotCollide() {
        let test = TestCache()
        test.cache.store(Data("a".utf8), forKey: "one", timeToLive: 60)
        test.cache.store(Data("b".utf8), forKey: "two", timeToLive: 60)

        #expect(test.cache.value(forKey: "one") == Data("a".utf8))
        #expect(test.cache.value(forKey: "two") == Data("b".utf8))
    }

    @Test func aCorruptEntryHasNoValue() throws {
        let test = TestCache()
        test.cache.store(payload, forKey: "key", timeToLive: 60)
        let file = try #require(FileManager.default.contentsOfDirectory(at: test.directory, includingPropertiesForKeys: nil).first)
        try Data("not json".utf8).write(to: file)

        #expect(test.cache.value(forKey: "key") == nil)
    }

    @Test func anAnswerFromAnEarlierVersionIsReadAgainFromTheNetwork() throws {
        let test = TestCache()
        test.cache.store(payload, forKey: "key", timeToLive: 60)
        let file = try #require(FileManager.default.contentsOfDirectory(at: test.directory, includingPropertiesForKeys: nil).first)
        try Data(#"{"expiresAt":800000000,"payload":"aGVsbG8="}"#.utf8).write(to: file)

        #expect(test.cache.value(forKey: "key") == nil)
    }

    @Test func aWriteThatFailsLeavesTheCacheEmpty() throws {
        let blocker = FileManager.default.temporaryDirectory.appending(path: "tvbox-blocker-\(UUID().uuidString)")
        try Data("file".utf8).write(to: blocker)
        let cache = ExpiringDiskCache(directory: blocker.appending(path: "inside"))

        cache.store(payload, forKey: "key", timeToLive: 60)

        #expect(cache.value(forKey: "key") == nil)
    }

    @Test func theStandardCacheStoresInsideTheSystemCachesDirectory() throws {
        let cache = ExpiringDiskCache.standard()
        let key = "tvbox-test-\(UUID().uuidString)"
        cache.store(payload, forKey: key, timeToLive: 60)
        #expect(cache.value(forKey: key) == payload)
        let directory = URL.cachesDirectory.appending(path: NetworkConstants.cacheDirectoryName)
        #expect(FileManager.default.fileExists(atPath: directory.path()))
    }

    @Test func pruningRemovesOnlyWhatIsTooOldForAnyUse() async throws {
        let test = TestCache()
        test.clock.move(to: .now)
        test.cache.store(payload, forKey: "old", timeToLive: 60)
        let old = try #require(FileManager.default.contentsOfDirectory(at: test.directory, includingPropertiesForKeys: nil).first)
        let longAgo = Date.now.addingTimeInterval(-2 * NetworkConstants.TimeToLive.month - NetworkConstants.staleGrace)
        try FileManager.default.setAttributes([.modificationDate: longAgo], ofItemAtPath: old.path())
        test.cache.store(payload, forKey: "new", timeToLive: 60)

        await test.cache.prune()

        #expect(test.cache.staleValue(forKey: "old") == nil)
        #expect(test.cache.value(forKey: "new") == payload)
    }

    @Test func pruningAFolderThatIsNotThereDoesNothing() async {
        let missing = FileManager.default.temporaryDirectory.appending(path: "tvbox-missing-\(UUID().uuidString)")
        await ExpiringDiskCache(directory: missing).prune()
        #expect(!FileManager.default.fileExists(atPath: missing.path()))
    }
}
