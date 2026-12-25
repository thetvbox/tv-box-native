import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// One bar of Watch Time's skyline: a month, or a year that opens when it's tapped.
struct SkylineBar: Identifiable, Equatable {
    let id: String
    let label: String
    let minutes: Int
    let isLit: Bool
    var scope: WatchTimeScope?

    /// Whole hours, rounded to the nearest.
    var hours: Int {
        WatchTimeTotal(scope: .allTime, episodes: 0, minutes: minutes).hours
    }
}

/// Bars that rise one after another like a skyline at night, the lit ones glowing with their hours on top.
struct WatchSkyline: View {
    let bars: [SkylineBar]
    var onPick: ((WatchTimeScope) -> Void)?
    @State private var isShown = false
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(spacing: Metrics.spacingTiny) {
            HStack(alignment: .bottom, spacing: ProfileViewConstants.WatchTime.barSpacing) {
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    column(bar, at: index)
                }
            }
            .frame(height: ProfileViewConstants.WatchTime.skylineHeight + (typeSize.isAccessibilitySize ? Metrics.spacingLarge : 0))
            HStack(spacing: ProfileViewConstants.WatchTime.barSpacing) {
                ForEach(Array(bars.enumerated()), id: \.element.id) { index, bar in
                    name(of: bar, at: index)
                }
            }
        }
        .accessibilityHidden(true)
        .overlay { targets }
        .motionSensitiveAnimation(.snappy, value: bars)
        .onAppear { isShown = true }
    }

    /// A tap area over the whole of each year, so short bars are as easy to pick as tall ones.
    @ViewBuilder private var targets: some View {
        if let onPick {
            HStack(spacing: 0) {
                ForEach(bars) { bar in
                    Button {
                        if let scope = bar.scope { onPick(scope) }
                    } label: {
                        Color.clear
                    }
                    .buttonStyle(BarPressStyle())
                    .accessibilityLabel(Text(verbatim: bar.label))
                    .accessibilityValue(Text("^[\(bar.hours) hour](inflect: true)"))
                    .accessibilityHint(Text("Shows this period's watch time."))
                    .accessibilityIdentifier(AccessibilityID.Profile.watchTimeBar(bar.id))
                }
            }
        }
    }

    private func column(_ bar: SkylineBar, at index: Int) -> some View {
        VStack(spacing: Metrics.spacingTiny) {
            Spacer(minLength: 0)
            if bar.isLit {
                Text("\(bar.hours)h")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .fixedSize()
            }
            RoundedRectangle(cornerRadius: ProfileViewConstants.WatchTime.barCorner, style: .continuous)
                .fill(.white.opacity(bar.isLit ? 1 : ProfileViewConstants.WatchTime.dimBarOpacity))
                .shadow(
                    color: .white.opacity(bar.isLit ? ProfileViewConstants.WatchTime.heroGlowOpacity : 0),
                    radius: ProfileViewConstants.WatchTime.barGlowRadius
                )
                .frame(maxWidth: ProfileViewConstants.WatchTime.widestBar)
                .frame(height: height(of: bar))
                .scaleEffect(y: isShown ? 1 : 0, anchor: .bottom)
                .motionSensitiveAnimation(.bouncy.delay(Double(index) * ProfileViewConstants.WatchTime.barStagger), value: isShown)
        }
        .frame(minWidth: 0, maxWidth: .infinity)
    }

    private func name(of bar: SkylineBar, at index: Int) -> some View {
        Text(verbatim: shows(labelAt: index) ? bar.label : " ")
            .font(.caption2.weight(bar.isLit ? .bold : .medium))
            .foregroundStyle(.white.opacity(bar.isLit ? 1 : ProfileViewConstants.WatchTime.quietTextOpacity))
            .lineLimit(1)
            .minimumScaleFactor(ProfileViewConstants.WatchTime.smallestLabelScale)
            .fixedSize(horizontal: bar.scope == nil, vertical: false)
            .frame(minWidth: 0, maxWidth: .infinity)
    }

    /// A bar rises in step with its minutes, and a sliver marks a month with none.
    private func height(of bar: SkylineBar) -> CGFloat {
        let tallest = max(bars.map(\.minutes).max() ?? 0, 1)
        let room = ProfileViewConstants.WatchTime.skylineHeight - ProfileViewConstants.WatchTime.barLabelRoom
        return max(room * CGFloat(bar.minutes) / CGFloat(tallest), ProfileViewConstants.WatchTime.shortestBar)
    }

    /// Every bar's name while they fit, and at the largest text sizes only every few of a year's months.
    private func shows(labelAt index: Int) -> Bool {
        guard typeSize.isAccessibilitySize, bars.count > ProfileViewConstants.WatchTime.mostLargeLabels else { return true }
        return index % ProfileViewConstants.WatchTime.largeLabelStep == 0
    }
}

#Preview {
    let minutes = [300, 900, 120, 0, 640, 1_200, 500, 80, 720, 400, 960, 1_800]
    WatchSkyline(bars: minutes.enumerated().map { index, minutes in
        SkylineBar(id: String(index), label: "J", minutes: minutes, isLit: minutes == 1_800)
    })
    .foregroundStyle(.white)
    .padding()
    .background(.black)
}
