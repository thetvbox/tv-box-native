import SwiftUI

/// Settles a card slightly under a finger, as App Store cards do; Reduce Motion keeps it still.
public struct PressableButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? Metrics.pressedScale : 1)
            .motionSensitiveAnimation(.snappy, value: configuration.isPressed)
    }
}

public extension ButtonStyle where Self == PressableButtonStyle {
    static var pressable: PressableButtonStyle { PressableButtonStyle() }
}
