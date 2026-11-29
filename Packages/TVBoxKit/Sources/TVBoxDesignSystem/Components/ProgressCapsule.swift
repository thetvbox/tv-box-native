import SwiftUI

/// A thin capsule filled from the leading edge as far as `fraction`, for how much of a season or a show is watched.
public struct ProgressCapsule<Fill: ShapeStyle, Track: ShapeStyle>: View {
    private let fraction: Double
    private let fill: Fill
    private let track: Track

    public init(fraction: Double, fill: Fill, track: Track) {
        self.fraction = fraction
        self.fill = fill
        self.track = track
    }

    public var body: some View {
        Capsule()
            .fill(track)
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(fill)
                    .scaleEffect(x: min(max(fraction, 0), 1), y: 1, anchor: .leading)
            }
            .accessibilityHidden(true)
    }
}

#Preview {
    ProgressCapsule(fraction: 0.4, fill: Palette.accent, track: Palette.quietFill)
        .frame(height: Metrics.progressCapsuleHeight)
        .padding()
}
