import Foundation
import TVBoxData

/// Artwork for UI tests: stills answer with a small wide gradient, title art with bars, and anything else with a small indigo poster.
nonisolated struct OfflineArtworkLoader: ImageDataLoader {
    func data(for url: URL) async throws -> Data {
        if url.path().hasPrefix(OfflinePictures.base.path()) { return try Self.picture(at: url) }
        return Data(base64Encoded: Self.image(at: "/" + url.lastPathComponent)) ?? Data()
    }

    /// A member's seeded picture; one a test saved is only in memory, where it already shows.
    private static func picture(at url: URL) throws -> Data {
        guard url.deletingLastPathComponent().path() == OfflinePictures.base.path(percentEncoded: true) + "/" else {
            throw URLError(.fileDoesNotExist)
        }
        return OfflinePictures.sunrise
    }

    private static func image(at path: String) -> String {
        if path == OfflineConstants.logoPath { return OfflineConstants.logoPNG }
        return path.hasPrefix(OfflineConstants.stillPathPrefix) ? OfflineConstants.stillPNG : OfflineConstants.posterPNG
    }
}
