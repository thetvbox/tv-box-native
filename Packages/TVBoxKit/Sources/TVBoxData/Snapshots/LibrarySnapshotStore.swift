import Foundation
import os

/// Where each member's `LibrarySnapshot` lives between launches: one small file per member in the caches directory,
/// which the system may clear, and which is only ever a head start, never the truth.
public nonisolated final class LibrarySnapshotStore: Sendable {
    private let directory: URL?
    private let logger = Logger(subsystem: DataLog.subsystem, category: DataLog.cacheCategory)

    /// A store in `directory`, or one that keeps nothing when it's nil, as UI tests need so no run sees another's rows.
    public init(directory: URL?) {
        self.directory = directory
    }

    /// The store the app uses, inside the system caches directory.
    public static func standard() -> LibrarySnapshotStore {
        LibrarySnapshotStore(directory: URL.cachesDirectory.appending(path: SnapshotConstants.directoryName))
    }

    /// The member's last snapshot, or nil when there's none or it can't be read, such as after the rows changed shape.
    public func read(userID: UUID) -> LibrarySnapshot? {
        guard let url = fileURL(for: userID), let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(LibrarySnapshot.self, from: data)
    }

    public func write(_ snapshot: LibrarySnapshot, userID: UUID) {
        guard let directory, let url = fileURL(for: userID) else { return }
        do {
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try JSONEncoder().encode(snapshot).write(to: url, options: .atomic)
        } catch {
            logger.error("Could not keep a library snapshot: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Forgets every member's snapshot, as signing out does.
    public func removeAll() {
        guard let directory else { return }
        try? FileManager.default.removeItem(at: directory)
    }

    private func fileURL(for userID: UUID) -> URL? {
        directory?.appending(path: userID.uuidString + SnapshotConstants.fileExtension)
    }
}

/// Where snapshots are kept.
nonisolated enum SnapshotConstants {
    static let directoryName = "library-snapshots"
    static let fileExtension = ".json"
}
