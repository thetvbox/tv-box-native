import SwiftUI

/// Sizes and SF Symbols of what someone sees before they have an account.
enum VisitorViewConstants {
    static let sheetPosterWidth: CGFloat = 104
    static let sheetMarkSize: CGFloat = 80
    /// Tall enough for the poster and every way to sign in, with the page still showing behind it.
    static let sheetFraction = 0.78

    enum Symbol {
        static let profile = "play.square.stack"
    }
}
