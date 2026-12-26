import Foundation

/// Sizes of the image caches, and how finely requested sizes are rounded.
public nonisolated enum ImageConstants {
    public static let memoryCostLimit = memoryMegabytes * bytesPerMegabyte
    static let diskCapacity = diskMegabytes * bytesPerMegabyte
    static let diskDirectoryName = "TVBoxImages"
    static let pixelStep = 64
    static let keySeparator = "#"
    private static let memoryMegabytes = 64
    private static let diskMegabytes = 256
    private static let bytesPerMegabyte = 1_048_576
}
