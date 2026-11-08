import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// One capsule per season, each filled as far as the member has watched it.
struct SeasonCapsules: View {
    let segments: [SeasonSegment]
    var onArtwork = false

    var body: some View {
        HStack(spacing: Metrics.progressCapsuleSpacing) {
            ForEach(segments, id: \.seasonNumber) { segment in
                Capsule()
                    .fill(track)
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(fill)
                            .scaleEffect(x: fraction(segment), y: 1, anchor: .leading)
                    }
                    .frame(height: Metrics.progressCapsuleHeight)
                    .clipShape(.capsule)
            }
        }
        .motionSensitiveAnimation(.snappy, value: segments)
        .accessibilityHidden(true)
    }

    private var track: AnyShapeStyle {
        onArtwork ? AnyShapeStyle(.white.opacity(ShowsViewConstants.artworkTrackOpacity)) : AnyShapeStyle(Palette.secondaryFill)
    }

    private var fill: AnyShapeStyle {
        onArtwork ? AnyShapeStyle(.white) : AnyShapeStyle(Palette.accent)
    }

    private func fraction(_ segment: SeasonSegment) -> CGFloat {
        segment.total > 0 ? CGFloat(segment.watched) / CGFloat(segment.total) : 0
    }
}

#Preview {
    SeasonCapsules(segments: [
        SeasonSegment(seasonNumber: 0, watched: 1, total: 1),
        SeasonSegment(seasonNumber: 1, watched: 0, total: 1)
    ])
    .padding()
}
