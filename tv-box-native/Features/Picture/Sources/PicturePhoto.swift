import CoreGraphics
import Foundation
import TVBoxData
import TVBoxSocial
import Vision

/// Reads a chosen photo and finds the largest face in it, on the device, to frame the picture around.
enum PicturePhoto {
    static func draft(from data: Data) async -> PictureDraft? {
        guard let photo = await read(data) else { return nil }
        return PictureDraft(photo: photo, face: await face(in: photo))
    }

    @concurrent
    private static func read(_ data: Data) async -> CGImage? {
        ImagePipeline.downsample(data, pixelSize: PictureViewConstants.photoPixels)
    }

    /// Vision counts up from the bottom, and the picture down from the top.
    @concurrent
    private static func face(in photo: CGImage) async -> CGRect? {
        let faces = (try? await DetectFaceRectanglesRequest().perform(on: photo)) ?? []
        // Not a key path: that also needs the box's setter, which iOS 26 lacks, and the app then can't open there at all.
        let largest = faces.map { $0.boundingBox.cgRect }.max { $0.height < $1.height }
        return largest.map { CGRect(x: $0.minX, y: 1 - $0.maxY, width: $0.width, height: $0.height) }
    }
}
