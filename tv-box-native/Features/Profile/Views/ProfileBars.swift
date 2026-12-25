import SwiftUI
import TVBoxDesignSystem

/// One bar of a profile chart, and what VoiceOver says for it.
struct ProfileBar: Identifiable, Equatable {
    let id: String
    /// The name under the bar; empty where only some bars are named.
    let label: String
    let value: Int
    let spokenName: Text
    let spokenValue: Text
}

/// The profile's one kind of chart: accent bars in faint slots, rising in turn as they appear; picking one fades the rest.
struct ProfileBars: View {
    let bars: [ProfileBar]
    var picked: String?
    let hint: Text
    let onPick: (String) -> Void
    @State private var isShown = false

    var body: some View {
        VStack(spacing: Metrics.spacingBullet) {
            HStack(alignment: .bottom, spacing: ProfileViewConstants.barSpacing) {
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    column(bar, at: index)
                }
            }
            .frame(height: ProfileViewConstants.chartHeight)
            HStack(spacing: ProfileViewConstants.barSpacing) {
                ForEach(bars) { bar in name(of: bar) }
            }
        }
        .accessibilityHidden(true)
        .overlay { targets }
        .motionSensitiveAnimation(.snappy, value: bars)
        .motionSensitiveAnimation(.snappy, value: picked)
        .sensoryFeedback(.selection, trigger: picked)
        .onAppear { isShown = true }
    }

    private func column(_ bar: ProfileBar, at index: Int) -> some View {
        ZStack(alignment: .bottom) {
            shape.fill(Palette.quietFill)
            shape.fill(Palette.accent.gradient)
                .frame(height: height(of: bar))
                .scaleEffect(y: isShown ? 1 : 0, anchor: .bottom)
                .opacity(picked == nil || picked == bar.id ? 1 : ProfileViewConstants.unselectedBarOpacity)
                .motionSensitiveAnimation(.smooth.delay(Double(index) * ProfileViewConstants.barStagger), value: isShown)
        }
        .frame(maxWidth: ProfileViewConstants.widestBar)
        .frame(maxWidth: .infinity)
    }

    private var shape: some Shape {
        RoundedRectangle(cornerRadius: ProfileViewConstants.chartCornerRadius, style: .continuous)
    }

    /// In step with its value beside the tallest, never so short that something reads as nothing.
    private func height(of bar: ProfileBar) -> CGFloat {
        let tallest = max(bars.map(\.value).max() ?? 0, 1)
        guard bar.value > 0 else { return 0 }
        return max(ProfileViewConstants.chartHeight * CGFloat(bar.value) / CGFloat(tallest), ProfileViewConstants.shortestBar)
    }

    private func name(of bar: ProfileBar) -> some View {
        Text(verbatim: bar.label)
            .font(.caption.weight(picked == bar.id ? .bold : .regular))
            .foregroundStyle(picked == bar.id ? Color.primary : Palette.secondaryText)
            .lineLimit(1)
            .minimumScaleFactor(ProfileViewConstants.smallestLabelScale)
            // Shrinks only for its bar's width, never because a column offers less height.
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity)
    }

    /// A tap area over the whole of each bar and its slot, so short bars are as easy to pick as tall ones.
    private var targets: some View {
        HStack(spacing: 0) {
            ForEach(bars) { bar in
                Button { onPick(bar.id) } label: { Color.clear }
                    .buttonStyle(BarPressStyle())
                    .disabled(bar.value == 0)
                    .accessibilityHidden(bar.value == 0)
                    .accessibilityLabel(bar.spokenName)
                    .accessibilityValue(bar.spokenValue)
                    .accessibilityAddTraits(picked == bar.id ? .isSelected : [])
                    .accessibilityHint(hint)
                    .accessibilityIdentifier(bar.id)
            }
        }
    }
}

#Preview {
    @Previewable @State var picked: String?
    ProfileBars(
        bars: ["J", "F", "M", "A", "M", "J"].enumerated().map { index, name in
            ProfileBar(id: String(index), label: name, value: index * index, spokenName: Text(name), spokenValue: Text(verbatim: ""))
        },
        picked: picked,
        hint: Text(verbatim: "")
    ) { picked = picked == $0 ? nil : $0 }
        .padding()
}
