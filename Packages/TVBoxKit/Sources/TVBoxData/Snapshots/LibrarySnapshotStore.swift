import Foundation
import os
import Synchronization

/// One small file per member in the caches directory, which the system may clear; only ever a head start, never the truth.
public nonisolated final class LibrarySnapshotStore: Sendable {
    private let directory: URL?
    private let options: Data.WritingOptions
    /// The snapshot read ahead at launch, until a snapshot is first asked for.
    private let ahead = Mutex(ReadAhead())
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.cacheCategory)

    /// A store in `directory`, or one that keeps nothing when it's nil, as UI tests need so no run sees another's rows.
    public init(directory: URL?, options: Data.WritingOptions = .atomic) {
        self.directory = directory
        self.options = options
    }

    /// The store the app uses, inside the system caches directory. Nobody can read it off a locked iPhone.
    public static func standard() -> LibrarySnapshotStore {
        LibrarySnapshotStore(
            directory: URL.cachesDirectory.appending(path: SnapshotConstants.directoryName),
            options: [.atomic, .completeFileProtectionUnlessOpen]
        )
    }

    /// The member's last snapshot, or nil when there's none or it can't be read, such as after the rows changed shape.
    public func read(userID: UUID) -> LibrarySnapshot? {
        let early = ahead.withLock { ahead in
            defer { ahead = ReadAhead(isOver: true) }
            return ahead.userID == userID ? ahead.snapshot : nil
        }
        return early ?? decoded(userID: userID)
    }

    /// Reads a member's snapshot away from the caller's thread.
    @concurrent
    public func readAside(userID: UUID) async -> LibrarySnapshot? {
        decoded(userID: userID)
    }

    /// Reads a member's snapshot before it's needed; whoever asks meanwhile waits only for what's left of it.
    @concurrent
    public func readAhead(userID: UUID) async {
        ahead.withLock { ahead in
            guard !ahead.isOver else { return }
            ahead = ReadAhead(userID: userID, snapshot: decoded(userID: userID))
        }
    }

    private func decoded(userID: UUID) -> LibrarySnapshot? {
        guard let url = fileURL(for: userID), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LibrarySnapshot.self, from: data)
    }

    public func write(_ snapshot: LibrarySnapshot, userID: UUID) {
        guard let directory, let url = fileURL(for: userID) else { return }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(snapshot).write(to: url, options: options)
        } catch {
            logger.error("Could not keep a library snapshot: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Forgets every member's snapshot, as signing out does.
    public func removeAll() {
        ahead.withLock { $0 = ReadAhead(isOver: true) }
        guard let directory else { return }
        try? FileManager.default.removeItem(at: directory)
    }

    /// Forgets the snapshots of everyone but these, such as someone unfollowed since.
    public func removeAll(except kept: Set<UUID>) {
        guard let directory, let files = try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)
        else { return }
        let names = Set(kept.map(\.uuidString))
        for file in files where !names.contains(file.deletingPathExtension().lastPathComponent) {
            try? FileManager.default.removeItem(at: file)
        }
    }

    private func fileURL(for userID: UUID) -> URL? {
        directory?.appending(path: userID.uuidString + SnapshotConstants.fileExtension)
    }
}

/// One member's snapshot, read before anyone asked.
private nonisolated struct ReadAhead: Sendable {
    var userID: UUID?
    var snapshot: LibrarySnapshot?
    /// True once a snapshot was asked for, after which reading ahead would only keep an old one around.
    var isOver = false
}

/// Where snapshots are kept.
nonisolated enum SnapshotConstants {
    static let directoryName = "library-snapshots"
    static let fileExtension = ".json"
}
