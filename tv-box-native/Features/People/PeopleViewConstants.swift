import Foundation

/// Sizes and SF Symbols for showing people.
enum PeopleViewConstants {
    static let monogramPaddingRatio = 0.12
    static let monogramMinimumScale = 0.5
    static let rowMonogramSize: CGFloat = 40
    static let headerMonogramSize: CGFloat = 96

    enum Symbol {
        static let follow = "person.badge.plus"
        static let following = "person.badge.checkmark"
        static let unfollow = "person.badge.minus"
        static let members = "person.2"
    }
}
