import Foundation
import TVBoxData

/// Artwork for UI tests: any address answers with the same small indigo poster, so artwork shows without the network.
nonisolated struct OfflineArtworkLoader: ImageDataLoader {
    func data(for url: URL) async throws -> Data {
        Data(base64Encoded: OfflineConstants.posterPNG) ?? Data()
    }
}
