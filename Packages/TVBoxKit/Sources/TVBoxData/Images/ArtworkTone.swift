import CoreGraphics

/// How light a picture with a clear background is, so title art too close to the page's colour can be drawn in the text's instead.
public nonisolated enum ArtworkTone {
    /// The sample's size on each side: enough to tell light from dark, and quick on any image.
    private static let side = 24
    private static let channels = 4
    /// How much red, green, and blue each count towards how light a colour looks.
    private static let weights = [red, green, blue]
    private static let red = 0.2126
    private static let green = 0.7152
    private static let blue = 0.0722
    private static let full = 255.0

    /// From 0 for black to 1 for white, over the parts that aren't clear; nil when it's all clear.
    public static func lightness(of image: CGImage) -> Double? {
        var pixels = [UInt8](repeating: 0, count: side * side * channels)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(
                data: buffer.baseAddress, width: side, height: side, bitsPerComponent: UInt8.bitWidth, bytesPerRow: side * channels,
                space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
            ) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        var light = 0.0
        var solid = 0.0
        for start in stride(from: 0, to: pixels.count, by: channels) {
            // Premultiplied, so each colour already counts as much as it shows.
            for (channel, weight) in weights.enumerated() { light += weight * Double(pixels[start + channel]) }
            solid += Double(pixels[start + channels - 1])
        }
        return solid > full ? light / solid : nil
    }
}
