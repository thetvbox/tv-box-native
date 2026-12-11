import SwiftUI
import UIKit

/// A pan that only starts when the finger moves more sideways than up or down, so a vertical drag still scrolls the page.
struct SidewaysPan: UIGestureRecognizerRepresentable {
    let onChange: (CGFloat) -> Void
    /// Where the finger lifted, or nil when the system cancelled the pan.
    let onEnd: (CGFloat?) -> Void

    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator {
        Coordinator()
    }

    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        let pan = UIPanGestureRecognizer()
        pan.delegate = context.coordinator
        return pan
    }

    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        let position = context.converter.localLocation.x
        switch recognizer.state {
        case .began, .changed: onChange(position)
        case .ended: onEnd(position)
        default: onEnd(nil)
        }
    }

    /// Lets the pan begin only for a sideways movement.
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ recognizer: UIGestureRecognizer) -> Bool {
            guard let pan = recognizer as? UIPanGestureRecognizer else { return true }
            let moved = pan.translation(in: pan.view)
            return abs(moved.x) > abs(moved.y)
        }
    }
}
