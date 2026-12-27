import Foundation

/// Sizes and SF Symbols for showing, finding, and answering people.
enum PeopleViewConstants {
    static let monogramFontRatio = 0.4
    static let monogramWidthRatio = 0.8
    static let rowMonogramSize: CGFloat = 40
    static let headerMonogramSize: CGFloat = 96
    /// How many faces a pile shows, how far each tucks under the last, and the ring that keeps them apart.
    static let piledFaces = 3
    static let pileOverlap: CGFloat = 0.35
    static let pileRing: CGFloat = 1.5
    static let pileFaceSize: CGFloat = 30
    static let lockSize: CGFloat = 56
    static let lockSymbolSize: CGFloat = 24

    enum Symbol {
        static let follow = "person.badge.plus"
        static let following = "person.badge.checkmark"
        static let requested = "person.badge.clock"
        static let unfollow = "person.badge.minus"
        /// Finding people to follow, kept apart from the Activity tab's two friends, which show at the foot of the same page.
        static let find = "person.badge.plus"
        static let noOneFound = "person.crop.circle.badge.questionmark"
        static let invite = "paperplane.fill"
        static let code = "qrcode"
        static let locked = "lock.fill"
        static let noRequests = "person.crop.circle.badge.checkmark"
        static let noFollows = "person.2"
    }

    /// The code that opens a profile: its width, the space around it, and the face over its middle.
    enum Code {
        static let width: CGFloat = 248
        static let padding: CGFloat = 28
        static let cornerRadius: CGFloat = 32
        /// Small enough that the code's own error correction still reads what the face covers.
        static let faceShare: CGFloat = 0.22
        static let faceRing: CGFloat = 5
        static let shadowRadius: CGFloat = 18
        static let shadowOpacity = 0.12
        /// A corner mark's ring and middle, in squares.
        static let markSquares: CGFloat = 7
        static let markMiddle: CGFloat = 3
        static let markRadius: CGFloat = 2.2
        static let markMiddleRadius: CGFloat = 1
        static let half: CGFloat = 0.5
    }
}
