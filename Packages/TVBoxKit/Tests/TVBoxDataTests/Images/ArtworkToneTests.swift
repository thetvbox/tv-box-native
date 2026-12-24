import CoreGraphics
import Testing
import TVBoxData

struct ArtworkToneTests {
    /// A clear picture with a bar of one grey across its middle, as title art is mostly clear.
    private func art(grey: CGFloat?) throws -> CGImage {
        let size = 60
        let context = CGContext(
            data: nil, width: size, height: size, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        if let grey {
            context?.setFillColor(red: grey, green: grey, blue: grey, alpha: 1)
            context?.fill(CGRect(x: 0, y: size / 3, width: size, height: size / 3))
        }
        return try #require(context?.makeImage())
    }

    @Test func onlyThePartsThatShowCount() throws {
        let white = try #require(ArtworkTone.lightness(of: art(grey: 1)))
        let black = try #require(ArtworkTone.lightness(of: art(grey: 0)))

        #expect(white > 0.95)
        #expect(black < 0.05)
    }

    @Test func aClearPictureHasNoTone() throws {
        let clear = try art(grey: nil)

        #expect(ArtworkTone.lightness(of: clear) == nil)
    }
}
