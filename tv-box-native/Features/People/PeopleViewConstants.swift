import Foundation

/// Sizes and SF Symbols for showing people.
enum PeopleViewConstants {
    static let monogramFontRatio = 0.4
    static let monogramWidthRatio = 0.8
    /// How much darker the foot of the circle is than its top.
    static let monogramShade = 0.18
    static let rowMonogramSize: CGFloat = 40
    static let headerMonogramSize: CGFloat = 96

    enum Symbol {
        static let follow = "person.badge.plus"
        static let following = "person.badge.checkmark"
        static let unfollow = "person.badge.minus"
        /// Finding people to follow, kept apart from the Activity tab's two friends, which show at the foot of the same page.
        static let members = "person.badge.plus"
        static let noFollows = "person.2"
    }
}
