import CoreGraphics
import Foundation

/// Limits and names for members, Compare, reports, and profile pictures.
nonisolated enum SocialConstants {
    /// The heading members whose names don't start with a letter share.
    static let otherSection = "#"
    static let percent = 100
    static let comparedGenres = 6
    static let genreSample = 60
    /// The most a report's details hold, as the database allows.
    static let reportDetailsLimit = 1000
    /// Where Supabase serves the public pictures bucket.
    static let picturesPath = "storage/v1/object/public/avatars"

    nonisolated enum Picture {
        /// How much of the circle's height a face found in a photo starts out filling.
        static let faceShare: CGFloat = 0.5
        /// How much of the circle's width a Memoji or emoji fills before it's zoomed.
        static let stickerShare: CGFloat = 0.78
        static let mostZoom: CGFloat = 5
        /// The saved picture's sides in pixels: sharp at the profile's size on the densest screen, and small to download.
        static let side = 512
        static let bitsPerComponent = 8
        static let quality = 0.82
    }
}
