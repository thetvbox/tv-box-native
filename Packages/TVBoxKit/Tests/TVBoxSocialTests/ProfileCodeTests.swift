import CoreGraphics
import CoreImage
import Foundation
import Testing
@testable import TVBoxSocial

/// One at a time, since tests counting the same lines at once can lose count, and coverage then reads them as never run.
@Suite(.serialized)
struct ProfileCodeTests {
    private let link = URL(string: "https://thetvbox.github.io/#/u/ada")

    @Test func theCodeReadsBackAsItsLinkWithAFaceOverItsMiddle() throws {
        let link = try #require(link)
        let code = try #require(ProfileCode(link))
        let image = try #require(Self.draw(code, covering: 0.22))

        let detector = try #require(CIDetector(ofType: CIDetectorTypeQRCode, context: nil, options: [
            CIDetectorAccuracy: CIDetectorAccuracyHigh
        ]))
        let read = detector.features(in: CIImage(cgImage: image)).compactMap { ($0 as? CIQRCodeFeature)?.messageString }

        #expect(read == [link.absoluteString])
    }

    @Test func theThreeCornerMarksAreKnownAndStartDark() throws {
        let link = try #require(link)
        let code = try #require(ProfileCode(link))
        let last = code.size - 1

        for (row, column) in [(0, 0), (0, last), (last, 0)] {
            #expect(code.isCornerMark(row: row, column: column))
            #expect(code.isDark(row: row, column: column))
        }
        #expect(!code.isCornerMark(row: last, column: last))
        #expect(!code.isCornerMark(row: code.size / 2, column: code.size / 2))
    }

    @Test func aLinkTooLongForACodeHasNone() throws {
        let link = try #require(URL(string: "https://thetvbox.github.io/" + String(repeating: "a", count: 4_000)))
        #expect(ProfileCode(link) == nil)
    }

    /// The code as black squares on white, with a white circle over part of its middle.
    private static func draw(_ code: ProfileCode, covering share: CGFloat) -> CGImage? {
        let (square, margin) = (8, 32)
        let side = code.size * square + margin * 2
        guard let context = CGContext(
            data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceGray(),
            bitmapInfo: CGImageAlphaInfo.none.rawValue
        ) else { return nil }
        context.setFillColor(gray: 1, alpha: 1)
        context.fill(CGRect(x: 0, y: 0, width: side, height: side))
        context.setFillColor(gray: 0, alpha: 1)
        for row in 0..<code.size {
            for column in 0..<code.size where code.isDark(row: row, column: column) {
                context.fill(CGRect(
                    x: margin + column * square, y: side - margin - (row + 1) * square, width: square, height: square
                ))
            }
        }
        context.setFillColor(gray: 1, alpha: 1)
        let hole = CGFloat(side) * share
        context.fillEllipse(in: CGRect(x: (CGFloat(side) - hole) / 2, y: (CGFloat(side) - hole) / 2, width: hole, height: hole))
        return context.makeImage()
    }
}
