import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Every season as a ring of how much is watched; the one on screen opens into a pill with its name, like Mail's categories.
struct SeasonPills: View {
    let segments: [SeasonSegment]
    let selected: Int?
    let onSelect: (Int) -> Void

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: Metrics.spacingXSmall) {
                    ForEach(segments, id: \.seasonNumber) { segment in
                        Button { onSelect(segment.seasonNumber) } label: {
                            SeasonPill(segment: segment, isOpen: segment.seasonNumber == selected)
                        }
                        .buttonStyle(.pressable)
                        .id(segment.seasonNumber)
                        .accessibilityIdentifier(AccessibilityID.ShowDetail.seasonProgress(segment.seasonNumber))
                    }
                }
                .padding(.vertical, Metrics.spacingTiny)
            }
            .scrollIndicators(.hidden)
            .pageScrollMargins()
            .onAppear { if let selected { proxy.scrollTo(selected, anchor: .center) } }
            .onChange(of: selected) { _, selected in
                guard let selected else { return }
                withAnimation(.snappy) { proxy.scrollTo(selected, anchor: .center) }
            }
        }
        .motionSensitiveAnimation(.snappy, value: selected)
        .motionSensitiveAnimation(.snappy, value: segments)
        .sensoryFeedback(.selection, trigger: selected)
    }
}

private struct SeasonPill: View {
    let segment: SeasonSegment
    let isOpen: Bool
    @ScaledMetric(relativeTo: .subheadline) private var ringSize = ShowDetailViewConstants.seasonRingSize

    var body: some View {
        HStack(spacing: Metrics.spacingXSmall) {
            ring
            if isOpen {
                VStack(alignment: .leading, spacing: 0) {
                    Text("Season \(segment.seasonNumber)")
                        .font(.subheadline.weight(.semibold))
                    Text("\(segment.watched) of \(segment.total)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(Palette.secondaryText)
                        .contentTransition(.numericText(value: Double(segment.watched)))
                }
                .fixedSize()
                .padding(.trailing, Metrics.spacingMedium)
                .transition(.opacity.combined(with: .scale(scale: Metrics.pressedScale, anchor: .leading)))
            }
        }
        .padding(ShowDetailViewConstants.seasonPillInset)
        .background(isOpen ? Palette.controlFill : .clear, in: .capsule)
        .contentShape(.capsule)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(spoken)
        .accessibilityHint(Text("Shows its episodes."))
        .accessibilityAddTraits(isOpen ? .isSelected : [])
    }

    private var ring: some View {
        let color = segment.isComplete ? Palette.success : Palette.accent
        return ZStack {
            Circle()
                .stroke(Palette.controlFill, lineWidth: ShowDetailViewConstants.seasonRingWidth)
            Circle()
                .trim(from: 0, to: segment.fraction)
                .stroke(color, style: StrokeStyle(lineWidth: ShowDetailViewConstants.seasonRingWidth, lineCap: .round))
                .rotationEffect(.degrees(ShowDetailViewConstants.ringStartDegrees))
            Text(segment.seasonNumber, format: .number)
                .font(.subheadline.weight(.bold).monospacedDigit())
                .foregroundStyle(Color.primary)
        }
        .padding(ShowDetailViewConstants.seasonRingWidth / Metrics.sides)
        .frame(width: ringSize, height: ringSize)
    }

    private var spoken: Text {
        if segment.isComplete { return Text("Season \(segment.seasonNumber), all \(segment.total) watched") }
        return Text("Season \(segment.seasonNumber), \(segment.watched) of \(segment.total) watched")
    }
}

#Preview {
    @Previewable @State var selected = 2
    SeasonPills(
        segments: [
            SeasonSegment(seasonNumber: 1, watched: 9, total: 9),
            SeasonSegment(seasonNumber: 2, watched: 4, total: 10),
            SeasonSegment(seasonNumber: 3, watched: 0, total: 8)
        ],
        selected: selected
    ) { selected = $0 }
}
