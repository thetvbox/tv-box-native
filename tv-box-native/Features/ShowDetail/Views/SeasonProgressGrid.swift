import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// A small card per season saying how much of it is watched, the season in progress outlined; tap one to see its episodes.
struct SeasonProgressGrid: View {
    let progress: SeasonProgress
    let onSelect: (Int) -> Void

    var body: some View {
        TileGrid(minimumWidth: ShowDetailViewConstants.seasonCellMinimumWidth, spacing: Metrics.spacingXSmall) {
            ForEach(progress.segments, id: \.seasonNumber) { segment in
                cell(segment)
            }
        }
    }

    private func cell(_ segment: SeasonSegment) -> some View {
        let isCurrent = segment.seasonNumber == progress.currentSeasonNumber && !isFinished
        return Button {
            onSelect(segment.seasonNumber)
        } label: {
            SeasonCell(segment: segment, isCurrent: isCurrent)
        }
        .buttonStyle(.pressable)
        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonProgress(segment.seasonNumber))
    }

    private var isFinished: Bool {
        progress.segments.allSatisfy(\.isComplete)
    }
}

private struct SeasonCell: View {
    let segment: SeasonSegment
    let isCurrent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            // The count drops under the name on a narrow cell, so neither is ever cut short.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingTiny) {
                    name
                    Spacer(minLength: 0)
                    count
                }
                VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                    name
                    count
                }
            }
            ProgressCapsule(fraction: segment.fraction, fill: isDone ? Palette.success : Palette.accent, track: Palette.card)
                .frame(height: Metrics.progressCapsuleHeight)
        }
        .padding(Metrics.spacingSmall)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.quietFill, in: .rect(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous)
                .strokeBorder(isCurrent ? Palette.accent : .clear, lineWidth: ShowDetailViewConstants.currentSeasonStroke)
        }
        .contentShape(.rect(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous))
        .motionSensitiveAnimation(.snappy, value: segment)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint(Text("Shows its episodes."))
    }

    private var isDone: Bool {
        segment.isComplete
    }

    private var name: some View {
        Text("Season \(segment.seasonNumber)")
            .font(.footnote.weight(.semibold))
            .foregroundStyle(Color.primary)
            .fixedSize()
    }

    @ViewBuilder private var count: some View {
        if isDone {
            Image(systemName: ShowDetailViewConstants.Symbol.seasonDone)
                .font(.footnote.weight(.bold))
                .foregroundStyle(Palette.success)
        } else {
            Text("\(segment.watched)/\(segment.total)")
                .font(.footnote.monospacedDigit())
                .foregroundStyle(Palette.secondaryText)
                .contentTransition(.numericText(value: Double(segment.watched)))
                .fixedSize()
        }
    }

    private var spoken: Text {
        if isDone { return Text("Season \(segment.seasonNumber), all \(segment.total) watched") }
        let current = isCurrent ? Text(", in progress") : Text(verbatim: "")
        return Text("Season \(segment.seasonNumber), \(segment.watched) of \(segment.total) watched\(current)")
    }
}

#Preview {
    let progress = SeasonProgress(
        segments: [
            SeasonSegment(seasonNumber: 1, watched: 9, total: 9),
            SeasonSegment(seasonNumber: 2, watched: 4, total: 10),
            SeasonSegment(seasonNumber: 3, watched: 0, total: 8)
        ],
        currentSeasonNumber: 2
    )
    SeasonProgressGrid(progress: progress) { _ in }
        .padding()
}
