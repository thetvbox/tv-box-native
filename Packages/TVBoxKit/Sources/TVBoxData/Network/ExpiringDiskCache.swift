import Foundation
import os
import TVBoxCore

/// A key-value cache on disk whose entries expire after a time to live; reads run side by side, since each entry is its own file.
public nonisolated final class ExpiringDiskCache: Sendable {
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
        guard let entry = (try? Data(contentsOf: url)).flatMap(CacheEntry.init(file:)) else { return nil }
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
            try entry.file.write(to: fileURL(for: key), options: .atomic)
        } catch {
            logger.error("Could not write a cache entry: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Removes answers too old for any use, which nothing asked for again would otherwise leave behind.
    @concurrent
    public func prune() async {
        let oldest = now().addingTimeInterval(-NetworkConstants.TimeToLive.month - NetworkConstants.staleGrace)
        let keys: Set<URLResourceKey> = [.contentModificationDateKey]
        let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: Array(keys))
        for file in files ?? [] {
            guard let changed = try? file.resourceValues(forKeys: keys).contentModificationDate, changed < oldest else { continue }
            removeFile(at: file)
        }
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

/// The bytes as they came, after a short mark and when they expire, so reading an answer costs no more than reading its file.
private nonisolated struct CacheEntry {
    private static let mark = Data("TVBOX1".utf8)
    private static let headerSize = mark.count + MemoryLayout<UInt64>.size

    let expiresAt: Date
    let payload: Data

    init(expiresAt: Date, payload: Data) {
        self.expiresAt = expiresAt
        self.payload = payload
    }

    /// Nil for anything this version didn't write.
    init?(file: Data) {
        guard file.count >= Self.headerSize, file.starts(with: Self.mark) else { return nil }
        let stamp = file.dropFirst(Self.mark.count).prefix(MemoryLayout<UInt64>.size)
        let bits = stamp.reduce(UInt64(0)) { $0 << UInt8.bitWidth | UInt64($1) }
        expiresAt = Date(timeIntervalSinceReferenceDate: Double(bitPattern: bits))
        payload = Data(file.dropFirst(Self.headerSize))
    }

    var file: Data {
        let bits = expiresAt.timeIntervalSinceReferenceDate.bitPattern.bigEndian
        return Self.mark + withUnsafeBytes(of: bits) { Data($0) } + payload
    }
}
