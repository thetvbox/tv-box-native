import Foundation
import os
import TVBoxCore

/// A key-value cache on disk whose entries expire after a time to live.
public actor ExpiringDiskCache {
    private let directory: URL
    private let now: @Sendable () -> Date
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.cacheCategory)

    public init(directory: URL, now: @escaping @Sendable () -> Date = { Date.now }) {
        self.directory = directory
        self.now = now
    }

    /// The cache the app uses, inside the system caches directory.
    public static func standard() -> ExpiringDiskCache {
        ExpiringDiskCache(directory: URL.cachesDirectory.appending(path: NetworkConstants.cacheDirectoryName))
    }

    /// The value until it expires.
    public func value(forKey key: String) -> Data? {
        guard let entry = entry(forKey: key), entry.expiresAt > now() else { return nil }
        return entry.payload
    }

    /// The value even after it expired, for a while, to show when nothing newer can be read.
    public func staleValue(forKey key: String) -> Data? {
        entry(forKey: key)?.payload
    }

    /// The entry for a key, removing it once it is past even the stale grace.
    private func entry(forKey key: String) -> CacheEntry? {
        let url = fileURL(for: key)
        guard let raw = try? Data(contentsOf: url), let entry = try? JSONDecoder().decode(CacheEntry.self, from: raw) else { return nil }
        guard entry.expiresAt.addingTimeInterval(NetworkConstants.staleGrace) > now() else {
            removeFile(at: url)
            return nil
        }
        return entry
    }

    public func store(_ data: Data, forKey key: String, timeToLive: TimeInterval) {
        let entry = CacheEntry(expiresAt: now().addingTimeInterval(timeToLive), payload: data)
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(entry).write(to: fileURL(for: key), options: .atomic)
        } catch {
            logger.error("Could not write a cache entry: \(error.localizedDescription, privacy: .public)")
        }
    }

    public func removeAll() {
        removeFile(at: directory)
    }

    private func fileURL(for key: String) -> URL {
        directory.appending(path: CryptoNonce.sha256(key)).appendingPathExtension(NetworkConstants.cacheFileExtension)
    }

    private func removeFile(at url: URL) {
        do {
            try FileManager.default.removeItem(at: url)
        } catch {
            logger.error("Could not remove a cache entry: \(error.localizedDescription, privacy: .public)")
        }
    }
}

private nonisolated struct CacheEntry: Codable {
    let expiresAt: Date
    let payload: Data
}
