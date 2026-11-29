import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Progress on a show's tile: a dot per earlier season, then a tick per episode of this one, white on the artwork.
struct TileProgress: View {
    let progress: SeasonProgress
    /// The season the next episode belongs to.
    let season: Int

    var body: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            if !earlier.isEmpty {
                EarlierSeasons(segments: earlier)
            }
            if let current {
                EpisodeTicks(segment: current)
            }
        }
        .foregroundStyle(.white)
        .motionSensitiveAnimation(.snappy, value: progress)
        .accessibilityHidden(true)
    }

    /// "Season 2 · 4 of 10 watched", the words over the ticks.
    static func caption(_ progress: SeasonProgress, season: Int) -> Text? {
        guard let current = progress.segments.first(where: { $0.seasonNumber == season }) else { return nil }
        return Text("Season \(season) · \(current.watched) of \(current.total) watched")
    }

    private var current: SeasonSegment? {
        progress.segments.first { $0.seasonNumber == season }
    }

    private var earlier: [SeasonSegment] {
        progress.segments.filter { $0.seasonNumber < season }
    }

    /// "Season 3, 4 of 10 watched, earlier seasons all watched" for VoiceOver.
    static func spoken(_ progress: SeasonProgress, season: Int) -> Text {
        guard let current = progress.segments.first(where: { $0.seasonNumber == season }) else { return Text(verbatim: "") }
        let earlier = progress.segments.filter { $0.seasonNumber < season }
        let done = earlier.count { $0.watched == $0.total }
        let thisSeason = Text("Season \(season), \(current.watched) of \(current.total) watched")
        if earlier.isEmpty { return thisSeason }
        if done == earlier.count { return Text("\(thisSeason), earlier seasons all watched") }
        return Text("\(thisSeason), \(done) of \(earlier.count) earlier seasons watched")
    }
}

/// A dot per earlier season, solid once it's all watched and hollow while some is left, or a count when there are many.
private struct EarlierSeasons: View {
    let segments: [SeasonSegment]

    var body: some View {
        if segments.count > HomeViewConstants.maxSeasonDots {
            Label {
                Text("S1–\(segments.count)")
            } icon: {
                Image(systemName: allWatched ? HomeViewConstants.Symbol.seasonsDone : HomeViewConstants.Symbol.seasonsPartial)
            }
            .labelStyle(.titleAndIcon)
            .font(TextRole.eyebrow.font)
        } else {
            HStack(spacing: HomeViewConstants.tickSpacing) {
                ForEach(segments, id: \.seasonNumber) { segment in
                    Circle()
                        .strokeBorder(.white, lineWidth: HomeViewConstants.dotStroke)
                        .background { Circle().fill(segment.watched == segment.total ? .white : .clear) }
                        .frame(width: HomeViewConstants.dotSize, height: HomeViewConstants.dotSize)
                }
            }
        }
    }

    private var allWatched: Bool {
        segments.allSatisfy { $0.watched == $0.total }
    }
}

/// A tick per episode of the season, filled for each one watched; a long season becomes one bar so the ticks stay legible.
private struct EpisodeTicks: View {
    let segment: SeasonSegment

    var body: some View {
        Group {
            if segment.total <= HomeViewConstants.maxEpisodeTicks {
                HStack(spacing: HomeViewConstants.tickSpacing) {
                    ForEach(0..<segment.total, id: \.self) { index in
                        Capsule().fill(index < segment.watched ? AnyShapeStyle(.white) : AnyShapeStyle(track))
                    }
                }
            } else {
                Capsule()
                    .fill(track)
                    .overlay(alignment: .leading) {
                        Capsule().fill(.white)
                            .scaleEffect(x: CGFloat(segment.watched) / CGFloat(max(segment.total, 1)), y: 1, anchor: .leading)
                    }
            }
        }
        .frame(height: HomeViewConstants.tileProgressHeight)
        .frame(maxWidth: .infinity)
    }

    private var track: Color {
        .white.opacity(HomeViewConstants.progressTrackOpacity)
    }
}

#Preview {
    let progress = SeasonProgress(
        segments: [
            SeasonSegment(seasonNumber: 1, watched: 8, total: 8),
            SeasonSegment(seasonNumber: 2, watched: 10, total: 10),
            SeasonSegment(seasonNumber: 3, watched: 4, total: 10)
        ],
        currentSeasonNumber: 3
    )
    TileProgress(progress: progress, season: 3)
        .padding()
        .background(.black)
}
