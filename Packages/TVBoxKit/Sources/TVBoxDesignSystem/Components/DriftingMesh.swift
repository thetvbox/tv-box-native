import SwiftUI

/// A mesh of nine colours whose inner points drift slowly; still, with no clock running, under Reduce Motion or `backgroundMotion` off.
public struct DriftingMesh: View {
    let colors: [Color]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.backgroundMotion) private var backgroundMotion

    /// Takes nine colours, row by row from the top left, such as one of `MeshPalette`'s.
    public init(colors: [Color]) {
        self.colors = colors
    }

    public var body: some View {
        Group {
            if reduceMotion || !backgroundMotion {
                mesh(at: 0)
            } else {
                TimelineView(.animation(minimumInterval: MeshMotion.frameInterval)) { context in
                    mesh(at: context.date.timeIntervalSinceReferenceDate)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private func mesh(at time: TimeInterval) -> some View {
        MeshGradient(width: MeshMotion.columns, height: MeshMotion.rows, points: Self.points(at: time), colors: colors)
    }

    /// The inner points circle slowly around where they rest; points on an edge slide along it, so the mesh always fills its frame.
    static func points(at time: TimeInterval) -> [SIMD2<Float>] {
        var points = MeshMotion.restingPoints
        for (order, index) in MeshMotion.movingPoints.enumerated() {
            let angle = time * MeshMotion.speed + Double(order) * MeshMotion.phaseStep
            let resting = points[index]
            let onSide = resting.x == 0 || resting.x == 1
            let onTopOrBottom = resting.y == 0 || resting.y == 1
            let offset = SIMD2(onSide ? 0 : Float(cos(angle)), onTopOrBottom ? 0 : Float(sin(angle))) * MeshMotion.drift
            points[index] = resting + offset
        }
        return points
    }
}

public extension EnvironmentValues {
    /// Whether mesh backgrounds drift; UI tests turn it off so accessibility audits see a steady screen.
    @Entry var backgroundMotion = true
}

#Preview {
    DriftingMesh(colors: MeshPalette.story(0))
        .ignoresSafeArea()
}
