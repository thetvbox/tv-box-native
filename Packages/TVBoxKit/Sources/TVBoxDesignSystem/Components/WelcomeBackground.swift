import SwiftUI

/// A softly drifting glow of brand colors over the top of the welcome screens, pastel in light mode and deep in dark; never behind actions.
public struct WelcomeBackground: View {
    @Environment(\.dynamicTypeSize) private var typeSize

    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            DriftingMesh(colors: MeshPalette.welcome)
                .frame(height: proxy.size.height * (typeSize.isAccessibilitySize ? WelcomeGlow.compactHeight : WelcomeGlow.height))
                .mask(LinearGradient(colors: [.black, .clear], startPoint: .center, endPoint: .bottom))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

#Preview {
    WelcomeBackground()
}
