import Foundation

/// Sizes, counts, and SF Symbols of the widgets.
enum WidgetConstants {
    static let mediumRows = 2
    static let largeRows = 5
    static let rowPosterWidth: CGFloat = 40
    static let rowPosterHeight: CGFloat = 60
    static let posterCorner: CGFloat = 8
    static let checkSize: CGFloat = 32
    static let markSize: CGFloat = 16
    static let spacing: CGFloat = 8
    static let tightSpacing: CGFloat = 2
    static let badgeSpacing: CGFloat = 4
    static let scrimOpacity = 0.75
    /// A long name takes a second line where there's room, shrinking no further than this.
    static let nameLines = 2
    static let minimumTextScale = 0.8

    /// The episode the widget gallery shows before the app has written anything.
    enum Sample {
        static let season = 2
        static let number = 5
        static let watched = 14
        static let total = 19
    }

    enum Symbol {
        static let check = "checkmark"
        static let caughtUp = "checkmark.circle"
        static let signIn = "person.crop.circle"
        static let app = "tv"
        static let logUpNext = "checkmark.rectangle.stack"
    }
}
