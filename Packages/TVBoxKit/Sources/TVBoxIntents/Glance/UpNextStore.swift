import Foundation

/// Keeps the latest up-next snapshot and its posters in the App Group, where the widgets read them.
public struct UpNextStore: Sendable {
    private let folder: URL

    /// Reads and writes in `folder`, or in the shared App Group when none is given.
    public init(folder: URL? = nil) {
        self.folder = folder
            ?? FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: IntentsConstants.appGroup)
            ?? FileManager.default.temporaryDirectory
    }

    /// The last snapshot written, or the empty one before the app has run.
    public func load() -> UpNextSnapshot {
        guard let data = try? Data(contentsOf: snapshotURL), let snapshot = try? Self.decoder.decode(UpNextSnapshot.self, from: data) else {
            return .empty
        }
        return snapshot
    }

    /// Writes the snapshot, keeping no more shows than a widget can show.
    public func save(_ snapshot: UpNextSnapshot) throws {
        let trimmed = UpNextSnapshot(
            episodes: Array(snapshot.episodes.prefix(IntentsConstants.glanceLimit)),
            isSignedIn: snapshot.isSignedIn
        )
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Self.encoder.encode(trimmed).write(to: snapshotURL, options: .atomic)
    }

    /// Where a show's poster is kept for the widgets.
    public func posterURL(showID: Int) -> URL {
        postersFolder
            .appending(path: String(showID))
            .appendingPathExtension(IntentsConstants.posterExtension)
    }

    /// Keeps a show's poster; the widgets can't fetch images themselves.
    func savePoster(_ data: Data, showID: Int) throws {
        let url = posterURL(showID: showID)
        try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try data.write(to: url, options: .atomic)
    }

    func hasPoster(showID: Int) -> Bool {
        FileManager.default.fileExists(atPath: posterURL(showID: showID).path(percentEncoded: false))
    }

    /// Removes posters no widget shows any more, which is all of them once signed out.
    func removePosters(except shows: Set<Int>) {
        let kept = Set(shows.map { posterURL(showID: $0).lastPathComponent })
        let posters = try? FileManager.default.contentsOfDirectory(at: postersFolder, includingPropertiesForKeys: nil)
        for poster in posters ?? [] where !kept.contains(poster.lastPathComponent) {
            try? FileManager.default.removeItem(at: poster)
        }
    }

    private var postersFolder: URL {
        folder.appending(path: IntentsConstants.postersFolder)
    }

    private var snapshotURL: URL {
        folder.appending(path: IntentsConstants.snapshotFile)
    }

    private static let encoder = JSONEncoder()
    private static let decoder = JSONDecoder()
}
