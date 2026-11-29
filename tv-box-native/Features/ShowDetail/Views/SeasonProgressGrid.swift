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
        progress.segments.allSatisfy { $0.watched == $0.total }
    }
}

private struct SeasonCell: View {
    let segment: SeasonSegment
    let isCurrent: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingXSmall) {
            HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingTiny) {
                Text("Season \(segment.seasonNumber)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Color.primary)
                    .lineLimit(1)
                Spacer(minLength: 0)
                if isDone {
                    Image(systemName: ShowDetailViewConstants.Symbol.seasonDone)
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Palette.success)
                } else {
                    Text("\(segment.watched)/\(segment.total)")
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.numericText(value: Double(segment.watched)))
                }
            }
            Capsule()
                .fill(Palette.quietFill)
                .overlay(alignment: .leading) {
                    Capsule()
                        .fill(isDone ? Palette.success : Palette.accent)
                        .scaleEffect(x: fraction, y: 1, anchor: .leading)
                }
                .frame(height: Metrics.progressCapsuleHeight)
        }
        .padding(Metrics.spacingSmall)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Palette.card, in: .rect(cornerRadius: ShowDetailViewConstants.seasonCellCornerRadius, style: .continuous))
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
        segment.total > 0 && segment.watched == segment.total
    }

    private var fraction: CGFloat {
        segment.total > 0 ? CGFloat(segment.watched) / CGFloat(segment.total) : 0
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
