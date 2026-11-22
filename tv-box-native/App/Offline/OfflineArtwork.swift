import Foundation
import TVBoxData

/// Artwork for UI tests: episode stills answer with a small wide gradient and anything else with a small indigo poster.
nonisolated struct OfflineArtworkLoader: ImageDataLoader {
    func data(for url: URL) async throws -> Data {
        let image = url.lastPathComponent.hasPrefix(String(OfflineConstants.stillPathPrefix.dropFirst()))
            ? OfflineConstants.stillPNG
            : OfflineConstants.posterPNG
        return Data(base64Encoded: image) ?? Data()
    }
}
