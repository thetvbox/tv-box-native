import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Progress on a show's tile: how many episodes of the season are watched and which seasons are done, over a tick per episode.
struct TileProgress: View {
    let progress: SeasonProgress
    /// The season the next episode belongs to.
    let season: Int

    var body: some View {
        if let current {
            VStack(alignment: .leading, spacing: Metrics.spacingBullet) {
                caption(current)
                EpisodeTicks(segment: current)
            }
            .foregroundStyle(.white)
            .motionSensitiveAnimation(.snappy, value: progress)
            .accessibilityHidden(true)
        }
    }

    /// Both at either end of one line, or the seasons under the count when the text is too large for that.
    private func caption(_ current: SeasonSegment) -> some View {
        let finished = Self.finished(progress, before: season)
        return FittingRow(spacing: Metrics.spacingTiny) {
            Text("\(current.watched) of \(current.total) watched")
                .fixedSize(horizontal: false, vertical: true)
                .contentTransition(.numericText())
            if !finished.isEmpty {
                FinishedSeasons(segments: finished)
                    .frame(maxWidth: .infinity, alignment: .trailing)
            }
        }
        .font(TextRole.eyebrow.font.monospacedDigit())
    }

    private var current: SeasonSegment? {
        progress.segments.first { $0.seasonNumber == season }
    }

    /// The seasons before one, once they're all watched, as they are before the season Home has the member on.
    private static func finished(_ progress: SeasonProgress, before season: Int) -> [SeasonSegment] {
        let earlier = progress.segments.filter { $0.seasonNumber < season }
        return earlier.allSatisfy(\.isComplete) ? earlier : []
    }

    /// "Season 3, 4 of 10 watched, earlier seasons all watched" for VoiceOver.
    static func spoken(_ progress: SeasonProgress, season: Int) -> Text {
        guard let current = progress.segments.first(where: { $0.seasonNumber == season }) else { return Text(verbatim: "") }
        let thisSeason = Text("Season \(season), \(current.watched) of \(current.total) watched")
        return finished(progress, before: season).isEmpty ? thisSeason : Text("\(thisSeason), earlier seasons all watched")
    }
}

/// The seasons watched before this one as one small tag, "✓ S1–5".
private struct FinishedSeasons: View {
    let segments: [SeasonSegment]

    var body: some View {
        HStack(spacing: HomeViewConstants.finishedTagSpacing) {
            Image(systemName: HomeViewConstants.Symbol.done)
                .fontWeight(.heavy)
                .imageScale(.small)
                .symbolEffect(.bounce, value: segments.count)
            Text(verbatim: range)
                .contentTransition(.numericText())
        }
        .padding(.horizontal, HomeViewConstants.finishedTagPadding)
        .padding(.vertical, HomeViewConstants.finishedTagInset)
        .background(.white.opacity(HomeViewConstants.finishedTagOpacity), in: .capsule)
        .fixedSize()
    }

    /// "S1", or "S1–5".
    private var range: String {
        let numbers = segments.map(\.seasonNumber)
        let first = numbers.min() ?? 1
        return numbers.count == 1 ? "S\(first)" : "S\(first)–\(numbers.max() ?? first)"
    }
}

/// A tick per episode of the season, filling one after another as the tile appears; a long season's ticks close up into one bar.
private struct EpisodeTicks: View {
    let segment: SeasonSegment
    @State private var isShown = false
    @Environment(\.accessibilityReduceMotion) private var reducesMotion

    var body: some View {
        HStack(spacing: closesUp ? 0 : HomeViewConstants.tickSpacing) {
            ForEach(0..<pieces, id: \.self) { index in
                let shape = closesUp ? AnyShape(.rect) : AnyShape(.capsule)
                shape
                    .fill(track)
                    .overlay {
                        shape
                            .fill(.white)
                            .scaleEffect(x: index < filled && (isShown || reducesMotion) ? 1 : 0, anchor: .leading)
                            .motionSensitiveAnimation(.snappy.delay(delay(index)), value: isShown)
                    }
            }
        }
        .onAppear { isShown = true }
        .frame(height: HomeViewConstants.tileProgressHeight)
        .frame(maxWidth: .infinity)
        .clipShape(.capsule)
    }

    /// Each filled tick follows the one before, the whole run taking the same moment however long the season is.
    private func delay(_ index: Int) -> Double {
        HomeViewConstants.tickCascadeSeconds * Double(index) / Double(max(filled, 1))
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
