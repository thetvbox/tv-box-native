import XCTest

/// Text's contrast read off its own screenshot, to settle a finding of Apple's audit that the pixels don't bear out.
enum MeasuredContrast {
    /// What WCAG asks of ordinary text.
    static let enough = 4.5
    /// How much of the picture its letters' own colour must fill to be read as text rather than the blur at their edges.
    private static let letterShare = 0.05
    private static let bytesPerPixel = 4
    /// Colours this close together count as one, so a background's faint noise doesn't split it.
    private static let step: UInt8 = 8

    /// True when a flat background and the letters on it plainly differ enough; false when either can't be told.
    @MainActor
    static func passes(_ element: XCUIElement?) -> Bool {
        guard let element, element.exists, let image = element.screenshot().image.cgImage else { return false }
        let colors = counts(in: image).sorted { $0.value > $1.value }
        guard let background = colors.first else { return false }
        let letters = Double(image.width * image.height) * letterShare
        let ratios = colors.dropFirst().filter { Double($0.value) > letters }.map { ratio($0.key, background.key) }
        return ratios.max().map { $0 >= enough } ?? false
    }

    private static func counts(in image: CGImage) -> [[UInt8]: Int] {
        var pixels = [UInt8](repeating: 0, count: image.width * image.height * bytesPerPixel)
        let context = CGContext(
            data: &pixels, width: image.width, height: image.height, bitsPerComponent: UInt8.bitWidth,
            bytesPerRow: image.width * bytesPerPixel, space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        )
        context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        var counts: [[UInt8]: Int] = [:]
        for start in stride(from: 0, to: pixels.count, by: bytesPerPixel) {
            counts[pixels[start..<start + 3].map { $0 / step * step }, default: 0] += 1
        }
        return counts
    }

    private static func ratio(_ first: [UInt8], _ second: [UInt8]) -> Double {
        let (dark, light) = (min(luminance(first), luminance(second)), max(luminance(first), luminance(second)))
        return (light + 0.05) / (dark + 0.05)
    }

    /// WCAG's relative luminance of an sRGB colour.
    private static func luminance(_ color: [UInt8]) -> Double {
        zip(color, [0.2126, 0.7152, 0.0722]).reduce(0) { sum, part in
            let value = Double(part.0) / Double(UInt8.max)
            return sum + part.1 * (value <= 0.03928 ? value / 12.92 : pow((value + 0.055) / 1.055, 2.4))
        }
    }
}
