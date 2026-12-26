import CoreImage
import CoreImage.CIFilterBuiltins
import TVBoxData
import TVBoxImport
import Vision

/// Compares a picture with TMDB's posters by how they look, on the device: the whole picture, its middle, and any poster standing in it.
nonisolated struct PosterLikeness {
    let artwork: ImagePipeline

    /// The nearest any part of the picture comes to each poster.
    @concurrent func distances(from picture: Data, to posters: [String]) async -> [String: Double] {
        guard !posters.isEmpty, let image = CIImage(data: picture, options: [.applyOrientationProperty: true]) else { return [:] }
        var looks: [FeaturePrintObservation] = []
        for part in [image] + Self.middles(of: image) + (await Self.posters(in: image)) {
            if let look = try? await GenerateImageFeaturePrintRequest().perform(on: part) { looks.append(look) }
        }
        let parts = looks
        return await boundedResults(for: posters) { path in
            guard let url = TmdbImage.poster(path),
                  let poster = await artwork.image(for: url, pixelSize: ImportViewConstants.Reading.posterPixels),
                  let look = try? await GenerateImageFeaturePrintRequest().perform(on: poster) else { return nil }
            return parts.compactMap { try? $0.distance(to: look) }.min()
        }
    }

    /// Poster-shaped middles of the picture, wide to narrow, for a poster whose edges can't be told from the wall it hangs on.
    private static func middles(of image: CIImage) -> [CIImage] {
        let whole = image.extent
        return ImportViewConstants.Reading.middleShares.map { share in
            let width = min(whole.width, whole.height * ShowsViewConstants.posterAspectRatio) * share
            let height = width / ShowsViewConstants.posterAspectRatio
            let half = ImportViewConstants.Reading.half
            let middle = CGRect(x: whole.midX - width * half, y: whole.midY - height * half, width: width, height: height)
            return image.cropped(to: middle).transformed(by: .init(translationX: -middle.minX, y: -middle.minY))
        }
    }

    /// Anything poster-shaped that takes up a good part of the picture, straightened as if seen face on.
    private static func posters(in image: CIImage) async -> [CIImage] {
        var request = DetectRectanglesRequest()
        request.maximumObservations = ImportViewConstants.Reading.mostPosters
        request.minimumAspectRatio = ImportViewConstants.Reading.narrowestPoster
        request.maximumAspectRatio = ImportViewConstants.Reading.widestPoster
        request.minimumSize = ImportViewConstants.Reading.smallestPoster
        request.minimumConfidence = ImportViewConstants.Reading.posterConfidence
        let found = (try? await request.perform(on: image)) ?? []
        return found.compactMap { straightened($0, in: image) }
    }

    private static func straightened(_ poster: RectangleObservation, in image: CIImage) -> CIImage? {
        let size = image.extent.size
        let filter = CIFilter.perspectiveCorrection()
        filter.inputImage = image
        filter.topLeft = poster.topLeft.toImageCoordinates(size)
        filter.topRight = poster.topRight.toImageCoordinates(size)
        filter.bottomLeft = poster.bottomLeft.toImageCoordinates(size)
        filter.bottomRight = poster.bottomRight.toImageCoordinates(size)
        return filter.outputImage.map { $0.transformed(by: .init(translationX: -$0.extent.minX, y: -$0.extent.minY)) }
    }
}
