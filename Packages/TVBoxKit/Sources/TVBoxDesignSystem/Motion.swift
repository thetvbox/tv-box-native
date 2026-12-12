import SwiftUI

/// The shared springs and timings of cards arriving and of placeholders waiting, so every shelf moves alike.
public nonisolated enum Motion {
    static let entranceDuration = 0.38
    static let entranceBounce = 0.16
    /// Cards landing on a shelf: quick, with a touch of bounce as they settle.
    public static let entrance: Animation = .spring(duration: entranceDuration, bounce: entranceBounce)
    /// The beat between one card and the next as a shelf fills from its leading edge.
    static let stagger = 0.03
    /// No card waits longer than this, however far along the shelf it sits.
    static let maximumDelay = 0.21
    /// How far a card travels as it slides in.
    static let entranceDistance: CGFloat = 56
    static let entranceScale = 0.94
    static let exitDuration = 0.12
    /// How faint placeholders get at the low point of their breath.
    static let placeholderFaint = 0.5
    static let placeholderBreath = 0.9
    /// How long a read can take before its spinner shows, so a quick one opens straight onto the page with no flash.
    static let spinnerDelay = 0.45
    static let spinnerFade = 0.2
    /// A loading spinner easing in only once the wait is long enough to notice.
    public static let spinnerReveal: Animation = .easeIn(duration: spinnerFade).delay(spinnerDelay)
}
