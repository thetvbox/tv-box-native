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
        let done = earlier.count(where: \.isComplete)
        let thisSeason = Text("Season \(season), \(current.watched) of \(current.total) watched")
        if earlier.isEmpty { return thisSeason }
        let before = done == earlier.count ? Text("earlier seasons all watched") : Text("\(done) of \(earlier.count) earlier seasons done")
        return Text("\(thisSeason), \(before)")
    }
}

/// "Season 2 · 8 of 12 watched" on one line, saying "S2" on a tile too narrow for the whole word.
struct TileCaption: View {
    let progress: SeasonProgress
    let season: Int

    var body: some View {
        if let current = progress.segments.first(where: { $0.seasonNumber == season }) {
            ViewThatFits(in: .horizontal) {
                Text("Season \(season) · \(current.watched) of \(current.total) watched")
                Text("S\(season) · \(current.watched) of \(current.total) watched")
                Text("S\(season) · \(current.watched) of \(current.total)")
            }
            .font(TextRole.eyebrow.font.monospacedDigit())
        }
    }
}

/// A dot per earlier season, solid once it's all watched and hollow while some is left; a long-running show keeps the latest few.
private struct EarlierSeasons: View {
    let segments: [SeasonSegment]

    var body: some View {
        HStack(spacing: HomeViewConstants.tickSpacing) {
            ForEach(segments.suffix(HomeViewConstants.maxSeasonDots), id: \.seasonNumber) { segment in
                Circle()
                    .strokeBorder(.white, lineWidth: HomeViewConstants.dotStroke)
                    .background { Circle().fill(segment.isComplete ? .white : .clear) }
                    .frame(width: HomeViewConstants.dotSize, height: HomeViewConstants.dotSize)
            }
        }
    }
}

/// A tick per episode of the season, filled for each one watched; a long season's ticks close up into one smooth bar.
private struct EpisodeTicks: View {
    let segment: SeasonSegment

    var body: some View {
        HStack(spacing: closesUp ? 0 : HomeViewConstants.tickSpacing) {
            ForEach(0..<pieces, id: \.self) { index in
                (closesUp ? AnyShape(.rect) : AnyShape(.capsule))
                    .fill(index < filled ? AnyShapeStyle(.white) : AnyShapeStyle(track))
            }
        }
        .frame(height: HomeViewConstants.tileProgressHeight)
        .frame(maxWidth: .infinity)
        .clipShape(.capsule)
    }

    private var closesUp: Bool {
        segment.total > HomeViewConstants.maxEpisodeTicks
    }

    private var pieces: Int {
        min(segment.total, HomeViewConstants.maxBarSegments)
    }

    /// Pieces filled: one per episode watched, scaled down for a longer season, full only once it's all watched.
    private var filled: Int {
        segment.watched >= segment.total ? pieces : min(pieces - 1, (segment.watched * pieces + segment.total - 1) / segment.total)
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
