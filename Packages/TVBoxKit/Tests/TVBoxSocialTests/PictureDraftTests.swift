import CoreGraphics
import Foundation
import ImageIO
import Testing
import TVBoxSocial

@MainActor
struct PictureDraftTests {
    private let blue = CGColor(srgbRed: 0, green: 0, blue: 1, alpha: 1)

    /// A plain red image, so what's drawn where can be read back.
    private func image(width: Int, height: Int) throws -> CGImage {
        let context = try #require(CGContext(
            data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        return try #require(context.makeImage())
    }

    /// The red and blue of one pixel, counted from the top left.
    private func pixel(_ image: CGImage, across: Int, down: Int) throws -> (red: UInt8, blue: UInt8) {
        let data = try #require(image.dataProvider?.data as Data?)
        let start = down * image.bytesPerRow + across * image.bitsPerPixel / 8
        return (data[start], data[start + 2])
    }

    @Test func aPhotoAlwaysFillsTheCircle() throws {
        let draft = PictureDraft(photo: try image(width: 200, height: 100))
        #expect(draft.drawnSize == CGSize(width: 2, height: 1))

        draft.move(to: CGSize(width: 9, height: 9))
        #expect(draft.offset == CGSize(width: 0.5, height: 0))
        draft.setZoom(3)
        draft.move(to: CGSize(width: -9, height: -9))
        #expect(draft.offset == CGSize(width: -2.5, height: -1))
        draft.setZoom(0)
        #expect(draft.zoom == 1)
        #expect(draft.offset == CGSize(width: -0.5, height: 0), "zooming out brings the edge back in")
    }

    @Test func aPhotoStartsOnTheFaceInIt() throws {
        let face = CGRect(x: 0.6, y: 0.2, width: 0.1, height: 0.2)
        let draft = PictureDraft(photo: try image(width: 200, height: 200), face: face)

        #expect(abs(draft.zoom - 2.5) < 0.001)
        #expect(abs(draft.offset.width - -0.375) < 0.001)
        #expect(abs(draft.offset.height - 0.5) < 0.001)
        #expect(PictureDraft(photo: try image(width: 20, height: 20), face: .zero).zoom == 1)
    }

    @Test func aStickerSitsWholeOnItsColour() throws {
        let draft = PictureDraft(sticker: try image(width: 100, height: 200))
        #expect(draft.drawnSize.height == 0.78)
        #expect(draft.drawnSize.width == 0.39)
        draft.move(to: CGSize(width: 9, height: -9))
        #expect(draft.offset == CGSize(width: 0.5, height: -0.5))

        draft.move(to: .zero)
        let picture = try #require(draft.render(side: 100, over: [blue, blue]))
        #expect(picture.width == 100)
        let middle = try pixel(picture, across: 50, down: 50)
        let corner = try pixel(picture, across: 2, down: 2)
        #expect(middle.red > 200)
        #expect(corner.blue > 200 && corner.red < 50)
    }

    @Test func movingDownDrawsItLower() throws {
        let draft = PictureDraft(sticker: try image(width: 100, height: 20))
        draft.move(to: CGSize(width: 0, height: 0.3))
        let picture = try #require(draft.render(side: 100, over: [blue, blue]))

        #expect(try pixel(picture, across: 50, down: 80).red > 200)
        #expect(try pixel(picture, across: 50, down: 20).blue > 200)
    }

    @Test func thePictureIsSavedAsASmallJPEG() throws {
        let draft = PictureDraft(photo: try image(width: 3_000, height: 2_000))
        let picture = try #require(draft.render(over: [blue, blue]))
        let data = try #require(PictureDraft.jpeg(picture))
        let source = try #require(CGImageSourceCreateWithData(data as CFData, nil))

        #expect(CGImageSourceGetType(source) as String? == "public.jpeg")
        #expect(picture.width == 512)
        #expect(data.count < 200_000)
    }
}
