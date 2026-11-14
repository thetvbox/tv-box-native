import SwiftUI

/// A softly drifting glow of brand colors over the top of the welcome screens, pastel in light mode and deep in dark; never behind actions.
public struct WelcomeBackground: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.welcomeMotion) private var welcomeMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    public init() {}

    public var body: some View {
        GeometryReader { proxy in
            TimelineView(.animation(minimumInterval: WelcomeMotion.frameInterval, paused: isStill)) { context in
                MeshGradient(
                    width: WelcomeMotion.columns,
                    height: WelcomeMotion.rows,
                    points: points(at: isStill ? 0 : context.date.timeIntervalSinceReferenceDate),
                    colors: colors
                )
            }
            .frame(height: proxy.size.height * (typeSize.isAccessibilitySize ? WelcomeMotion.compactGlowHeight : WelcomeMotion.glowHeight))
            .mask(LinearGradient(colors: [.black, .clear], startPoint: .center, endPoint: .bottom))
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private var isStill: Bool {
        reduceMotion || !welcomeMotion
    }

    private var colors: [Color] {
        let base = Color(WelcomeMotion.Asset.base, bundle: .module)
        let blue = Color(WelcomeMotion.Asset.blue, bundle: .module)
        let violet = Color(WelcomeMotion.Asset.violet, bundle: .module)
        let teal = Color(WelcomeMotion.Asset.teal, bundle: .module)
        return [blue, violet, teal, base, base, base, base, base, base]
    }

    /// The inner points circle slowly around where they rest; points on an edge slide along it, so the mesh always fills the screen.
    private func points(at time: TimeInterval) -> [SIMD2<Float>] {
        var points = WelcomeMotion.restingPoints
        for (order, index) in WelcomeMotion.movingPoints.enumerated() {
            let angle = time * WelcomeMotion.speed + Double(order) * WelcomeMotion.phaseStep
            let resting = points[index]
            let onSide = resting.x == 0 || resting.x == 1
            let onTopOrBottom = resting.y == 0 || resting.y == 1
            let offset = SIMD2(onSide ? 0 : Float(cos(angle)), onTopOrBottom ? 0 : Float(sin(angle))) * WelcomeMotion.drift
            points[index] = resting + offset
        }
        return points
    }
}

public extension EnvironmentValues {
    /// Whether welcome backgrounds drift; UI tests turn it off so accessibility audits see a steady screen.
    @Entry var welcomeMotion = true
}

#Preview {
    WelcomeBackground()
}
