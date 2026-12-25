import CoreGraphics
import Foundation
import ImageIO
import Observation
import UniformTypeIdentifiers

/// A picture being fitted to its circle: a photo that always fills it, or a Memoji or emoji sitting on a colour.
@MainActor
@Observable
public final class PictureDraft {
    public nonisolated enum Kind: Sendable {
        case photo
        case sticker
    }

    public let image: CGImage
    public let kind: Kind
    public private(set) var zoom: CGFloat = 1
    /// How far the image's middle sits from the circle's, in shares of the circle's width.
    public private(set) var offset: CGSize = .zero

    /// A photo filling the circle, starting on the face in it: its place in the photo from the top left, each side counting as one.
    public init(photo: CGImage, face: CGRect? = nil) {
        image = photo
        kind = .photo
        guard let face, face.height > 0 else { return }
        setZoom(SocialConstants.Picture.faceShare / (face.height * drawnSize.height))
        move(to: CGSize(width: (Self.middle - face.midX) * drawnSize.width, height: (Self.middle - face.midY) * drawnSize.height))
    }

    public init(sticker: CGImage) {
        image = sticker
        kind = .sticker
    }

    /// The image's size at the zoom picked, in shares of the circle's width.
    public var drawnSize: CGSize {
        let aspect = CGFloat(image.width) / CGFloat(max(image.height, 1))
        let base = switch kind {
        case .photo: CGSize(width: max(aspect, 1), height: max(1 / aspect, 1))
        case .sticker: CGSize(
            width: SocialConstants.Picture.stickerShare * min(aspect, 1),
            height: SocialConstants.Picture.stickerShare * min(1 / aspect, 1)
        )
        }
        return CGSize(width: base.width * zoom, height: base.height * zoom)
    }

    public func setZoom(_ value: CGFloat) {
        zoom = min(max(value, 1), SocialConstants.Picture.mostZoom)
        move(to: offset)
    }

    /// Moves the image, never so far that a photo leaves part of the circle empty or a sticker gets lost.
    public func move(to place: CGSize) {
        let size = drawnSize
        let reach = switch kind {
        case .photo: CGSize(width: (size.width - 1) * Self.middle, height: (size.height - 1) * Self.middle)
        case .sticker: CGSize(width: Self.middle, height: Self.middle)
        }
        offset = CGSize(
            width: min(max(place.width, -reach.width), reach.width), height: min(max(place.height, -reach.height), reach.height)
        )
    }

    /// The square the circle is cut from, over the colours running down behind it; drawing it anew leaves the photo's location out.
    public func render(side: Int? = nil, over colors: [CGColor]) -> CGImage? {
        let side = side ?? SocialConstants.Picture.side
        guard let space = CGColorSpace(name: CGColorSpace.sRGB), let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: SocialConstants.Picture.bitsPerComponent, bytesPerRow: 0,
            space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else { return nil }
        let length = CGFloat(side)
        if let gradient = CGGradient(colorsSpace: space, colors: colors as CFArray, locations: nil) {
            context.drawLinearGradient(gradient, start: CGPoint(x: 0, y: length), end: .zero, options: [])
        }
        context.interpolationQuality = .high
        let size = CGSize(width: drawnSize.width * length, height: drawnSize.height * length)
        // Core Graphics counts up from the bottom, and the offset down from the top.
        let middle = CGPoint(x: (Self.middle + offset.width) * length, y: (Self.middle - offset.height) * length)
        context.draw(image, in: CGRect(
            x: middle.x - size.width * Self.middle, y: middle.y - size.height * Self.middle, width: size.width, height: size.height
        ))
        return context.makeImage()
    }

    /// A finished picture as the small JPEG that's uploaded.
    public nonisolated static func jpeg(_ image: CGImage) -> Data? {
        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        let options = [kCGImageDestinationLossyCompressionQuality: SocialConstants.Picture.quality] as CFDictionary
        CGImageDestinationAddImage(destination, image, options)
        return CGImageDestinationFinalize(destination) ? data as Data : nil
    }

    private static let middle: CGFloat = 0.5
}
