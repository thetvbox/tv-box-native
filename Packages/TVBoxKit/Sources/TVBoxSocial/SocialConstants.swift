import CoreGraphics
import Foundation

/// Limits and names for members, Compare, reports, and profile pictures.
public nonisolated enum SocialConstants {
    /// The fewest letters worth searching people for, as the database asks too.
    static let shortestSearch = 2
    /// How long typing rests before people are searched for.
    public static let searchPause = Duration.milliseconds(searchPauseMilliseconds)
    private static let searchPauseMilliseconds = 300
    static let percent = 100
    static let comparedGenres = 6
    static let genreSample = 60
    /// The most a report's details hold, as the database allows.
    static let reportDetailsLimit = 1000
    /// Where Supabase serves the public pictures bucket.
    static let picturesPath = "storage/v1/object/public/avatars"

    nonisolated enum Code {
        /// Up to 30% of the code can be hidden and still be read, which leaves room for a face.
        static let correction = "H"
        static let edge = 1
        static let sides = 2
        static let middleGrey: UInt8 = 128
        /// The squares along each side of a corner mark.
        static let cornerMark = 7
    }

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
