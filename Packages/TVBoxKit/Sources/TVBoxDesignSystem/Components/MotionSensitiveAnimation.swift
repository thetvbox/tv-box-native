import SwiftUI

public extension View {
    /// Animates changes to `value`, except when Reduce Motion is on.
    func motionSensitiveAnimation<Value: Equatable>(_ animation: Animation? = .default, value: Value) -> some View {
        modifier(MotionSensitiveAnimation(animation: animation, value: value))
    }
}

private struct MotionSensitiveAnimation<Value: Equatable>: ViewModifier {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let animation: Animation?
    let value: Value

    func body(content: Content) -> some View {
        content.animation(reduceMotion ? nil : animation, value: value)
    }
}
