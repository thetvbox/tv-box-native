import SwiftUI
import TVBoxDesignSystem

/// An unseen tap area over a chart's bar; the bar itself shows what's picked, so nothing is drawn around it.
struct BarPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .contentShape(.rect)
    }
}

#Preview {
    Button {} label: {
        Palette.quietFill
    }
    .buttonStyle(BarPressStyle())
    .frame(width: ProfileViewConstants.WatchTime.widestBar, height: ProfileViewConstants.chartHeight)
}
