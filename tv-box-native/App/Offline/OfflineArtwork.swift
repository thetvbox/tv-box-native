import Foundation
import TVBoxData

/// Artwork for UI tests: stills answer with a small wide gradient, title art with bars, and anything else with a small indigo poster.
nonisolated struct OfflineArtworkLoader: ImageDataLoader {
    func data(for url: URL) async throws -> Data {
        Data(base64Encoded: Self.image(at: "/" + url.lastPathComponent)) ?? Data()
    }

    private static func image(at path: String) -> String {
        if path == OfflineConstants.logoPath { return OfflineConstants.logoPNG }
        return path.hasPrefix(OfflineConstants.stillPathPrefix) ? OfflineConstants.stillPNG : OfflineConstants.posterPNG
    }
}
