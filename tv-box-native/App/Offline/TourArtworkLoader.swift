import Foundation
import TVBoxData

/// Artwork for the App Store screenshots: real TMDB images, with each seeded row's stand-in poster address swapped for its show's.
nonisolated struct TourArtworkLoader: ImageDataLoader {
    let tmdb: any TmdbService
    private let images = URLSessionImageLoader()

    func data(for url: URL) async throws -> Data {
        guard let showID = Int(url.lastPathComponent.replacing(OfflineConstants.tourPosterPrefix, with: "")) else {
            return try await images.data(for: url)
        }
        let poster = try await tmdb.showDetail(id: showID).posterPath ?? ""
        return try await images.data(for: url.deletingLastPathComponent().appending(path: poster))
    }
}
