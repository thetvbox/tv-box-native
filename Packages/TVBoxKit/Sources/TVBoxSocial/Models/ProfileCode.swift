import CoreGraphics
import CoreImage
import CoreImage.CIFilterBuiltins
import Foundation

/// A profile's link as a QR code: which squares are dark, for the app to draw in its own style.
public nonisolated struct ProfileCode: Equatable, Sendable {
    /// How many squares each side has.
    public let size: Int
    private let dark: [Bool]

    /// Leaves room for a picture in the middle with the strongest error correction; nil for a link too long for a code.
    public init?(_ link: URL) {
        let filter = CIFilter.qrCodeGenerator()
        filter.message = Data(link.absoluteString.utf8)
        filter.correctionLevel = SocialConstants.Code.correction
        guard let image = filter.outputImage, let picture = CIContext().createCGImage(image, from: image.extent),
              let pixels = Self.greys(of: picture) else { return nil }
        let side = picture.width
        // The generator leaves a white edge, which the card around the code gives instead.
        let edge = SocialConstants.Code.edge
        let inner = side - edge * SocialConstants.Code.sides
        guard inner > 0 else { return nil }
        size = inner
        dark = (0..<inner * inner).map { index in
            pixels[(index / inner + edge) * side + index % inner + edge] < SocialConstants.Code.middleGrey
        }
    }

    /// How light each pixel is, row by row from the top.
    private static func greys(of picture: CGImage) -> [UInt8]? {
        let side = picture.width
        var pixels = [UInt8](repeating: .max, count: side * side)
        let isDrawn = pixels.withUnsafeMutableBytes { bytes in
            guard let context = CGContext(
                data: bytes.baseAddress, width: side, height: side, bitsPerComponent: UInt8.bitWidth, bytesPerRow: side,
                space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue
            ) else { return false }
            context.interpolationQuality = .none
            context.draw(picture, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        return isDrawn ? pixels : nil
    }

    public func isDark(row: Int, column: Int) -> Bool {
        dark[row * size + column]
    }

    /// Whether a square belongs to one of the three corner marks a camera finds the code by.
    public func isCornerMark(row: Int, column: Int) -> Bool {
        let far = size - SocialConstants.Code.cornerMark
        let near = SocialConstants.Code.cornerMark
        return (row < near && column < near) || (row < near && column >= far) || (row >= far && column < near)
    }
}
