import SwiftUI

/// The app icon exactly as the Home Screen shows it, in its light or dark look to match the screen, already shaped and edged.
public struct AppMark: View {
    /// The icon on its own, for places that need image-only modifiers such as a widget's rendering mode.
    public static let image = Image("AppMark", bundle: .module)

    private let size: CGFloat

    public init(size: CGFloat) {
        self.size = size
    }

    public var body: some View {
        Self.image
            .resizable()
            .scaledToFit()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

#Preview {
    HStack {
        AppMark(size: 120)
        AppMark(size: 24)
    }
}
