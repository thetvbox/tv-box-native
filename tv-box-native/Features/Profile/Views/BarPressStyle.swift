import SwiftUI
import TVBoxDesignSystem

/// Lights a bar's column while a finger is on it and outlines it once picked, so it's clear which bar is chosen.
struct BarPressStyle: ButtonStyle {
    let isSelected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Palette.accent.opacity(configuration.isPressed || isSelected ? ProfileViewConstants.barPressOpacity : 0),
                in: .rect(cornerRadius: ProfileViewConstants.chartCornerRadius)
            )
            .overlay {
                RoundedRectangle(cornerRadius: ProfileViewConstants.chartCornerRadius)
                    .strokeBorder(Palette.accent, lineWidth: isSelected ? ProfileViewConstants.selectedBarStroke : 0)
            }
            .contentShape(.rect)
    }
}

#Preview {
    Button {} label: {
        Color.clear
    }
    .buttonStyle(BarPressStyle(isSelected: true))
    .frame(width: ProfileViewConstants.librarySymbolSize, height: ProfileViewConstants.chartHeight)
}
