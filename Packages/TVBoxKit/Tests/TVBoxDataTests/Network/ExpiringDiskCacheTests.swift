import Foundation
import Testing
@testable import TVBoxData

struct ExpiringDiskCacheTests {
    private let payload = Data("hello".utf8)

    @Test func aStoredValueIsReturnedUntilItExpires() async {
        let test = TestCache()
        await test.cache.store(payload, forKey: "key", timeToLive: 60)

        #expect(await test.cache.value(forKey: "key") == payload)

        test.clock.advance(by: 61)
        #expect(await test.cache.value(forKey: "key") == nil)
    }

    @Test func anExpiredEntryStaysForAWhileForWhenTheNetworkIsDown() async {
        let test = TestCache()
        await test.cache.store(payload, forKey: "key", timeToLive: 1)
        test.clock.advance(by: 2)

        #expect(await test.cache.value(forKey: "key") == nil)
        #expect(await test.cache.staleValue(forKey: "key") == payload)
    }

    @Test func anEntryPastItsGraceIsRemovedFromDisk() async throws {
        let test = TestCache()
        await test.cache.store(payload, forKey: "key", timeToLive: 1)
        test.clock.advance(by: 2 + NetworkConstants.staleGrace)
        _ = await test.cache.value(forKey: "key")

        let files = try FileManager.default.contentsOfDirectory(atPath: test.directory.path)
        #expect(files.isEmpty)
    }

    @Test func anUnknownKeyHasNoValue() async {
        let test = TestCache()
        #expect(await test.cache.value(forKey: "missing") == nil)
    }

    @Test func differentKeysDoNotCollide() async {
        let test = TestCache()
        await test.cache.store(Data("a".utf8), forKey: "one", timeToLive: 60)
        await test.cache.store(Data("b".utf8), forKey: "two", timeToLive: 60)

        #expect(await test.cache.value(forKey: "one") == Data("a".utf8))
        #expect(await test.cache.value(forKey: "two") == Data("b".utf8))
    }

    @Test func aCorruptEntryHasNoValue() async throws {
        let test = TestCache()
        await test.cache.store(payload, forKey: "key", timeToLive: 60)
        let file = try #require(FileManager.default.contentsOfDirectory(at: test.directory, includingPropertiesForKeys: nil).first)
        try Data("not json".utf8).write(to: file)

        #expect(await test.cache.value(forKey: "key") == nil)
    }

    @Test func removingEverythingEmptiesTheCache() async {
        let test = TestCache()
        await test.cache.store(payload, forKey: "key", timeToLive: 60)

        await test.cache.removeAll()

        #expect(await test.cache.value(forKey: "key") == nil)
        #expect(!FileManager.default.fileExists(atPath: test.directory.path))
    }

    @Test func removingFromACacheThatNeverWroteIsHarmless() async {
        let test = TestCache()
        await test.cache.removeAll()
        #expect(await test.cache.value(forKey: "key") == nil)
    }

    @Test func aWriteThatFailsLeavesTheCacheEmpty() async throws {
        let blocker = FileManager.default.temporaryDirectory.appending(path: "tvbox-blocker-\(UUID().uuidString)")
        try Data("file".utf8).write(to: blocker)
        let cache = ExpiringDiskCache(directory: blocker.appending(path: "inside"))

        await cache.store(payload, forKey: "key", timeToLive: 60)

        #expect(await cache.value(forKey: "key") == nil)
    }

    @Test func theStandardCacheStoresInsideTheSystemCachesDirectory() async throws {
        let cache = ExpiringDiskCache.standard()
        let key = "tvbox-test-\(UUID().uuidString)"
        await cache.store(payload, forKey: key, timeToLive: 60)
        #expect(await cache.value(forKey: key) == payload)
        let directory = URL.cachesDirectory.appending(path: NetworkConstants.cacheDirectoryName)
        #expect(FileManager.default.fileExists(atPath: directory.path()))
    }
}
