import SwiftUI

/// A mesh of nine colours that flows to a new place each time `step` changes and then rests, so it costs nothing while it's still.
public struct FlowingMesh: View {
    private let colors: [Color]
    private let step: Int

    /// Takes nine colours, row by row from the top left, such as one of `MeshPalette`'s.
    public init(colors: [Color], step: Int) {
        self.colors = colors
        self.step = step
    }

    public var body: some View {
        MeshGradient(
            width: MeshMotion.columns,
            height: MeshMotion.rows,
            points: DriftingMesh.points(at: Double(step) * MeshMotion.flowStep, drift: MeshMotion.flow),
            colors: colors
        )
        .motionSensitiveAnimation(.smooth(duration: MeshMotion.flowSeconds), value: step)
        .accessibilityHidden(true)
    }
}

#Preview {
    @Previewable @State var step = 0
    FlowingMesh(colors: MeshPalette.night, step: step)
        .onTapGesture { step += 1 }
}
