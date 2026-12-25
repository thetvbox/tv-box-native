import Foundation
import TVBoxImport

/// One opening of Import, with the files another app shared, if any.
struct ImportRequest: Identifiable {
    /// How long to wait for more of the files shared together.
    static let gatheringTime: Duration = .milliseconds(gatheringMilliseconds)
    private static let gatheringMilliseconds = 300

    let id = UUID()
    var files: [URL] = []
}

/// Reads files picked in Files or shared from another app.
nonisolated enum BroughtFiles {
    /// Where iOS leaves its own copy of a file shared to TV Box.
    private static let inbox = "Inbox"

    @concurrent static func read(_ files: [URL]) async -> [ImportInput] {
        files.map { file in
            defer { discardCopy(file) }
            return .file(name: file.lastPathComponent, data: contents(of: file))
        }
    }

    /// A file from iCloud Drive or another app is lent for the read, then handed back.
    static func contents(of file: URL) -> Data {
        let lent = file.startAccessingSecurityScopedResource()
        defer { if lent { file.stopAccessingSecurityScopedResource() } }
        return (try? Data(contentsOf: file)) ?? Data()
    }

    /// Removes iOS's copy once it's read; anyone's own file is left alone.
    private static func discardCopy(_ file: URL) {
        guard file.deletingLastPathComponent().lastPathComponent == inbox else { return }
        try? FileManager.default.removeItem(at: file)
    }
}
