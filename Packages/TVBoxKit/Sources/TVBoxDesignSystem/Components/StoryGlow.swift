import SwiftUI

/// A slowly drifting blue, violet, and teal glow behind a card that opens a story, such as Year in Review.
public struct StoryGlow: View {
    public init() {}

    public var body: some View {
        DriftingMesh(colors: MeshPalette.story)
    }
}

#Preview {
    StoryGlow()
        .frame(height: 160)
        .padding()
}
