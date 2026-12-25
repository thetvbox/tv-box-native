import SwiftUI
import TVBoxDesignSystem

extension View {
    /// A ring around a picture that's chosen and a check on its corner, the same on services, people, and anything else picked by sight.
    func chosenMark(_ isChosen: Bool, in shape: some InsettableShape) -> some View {
        overlay {
            if isChosen {
                shape
                    .strokeBorder(Palette.prominentFill, lineWidth: ShowsViewConstants.chosenRingWidth)
                    .transition(.opacity)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if isChosen {
                Image(systemName: ShowsViewConstants.Symbol.chosen)
                    .font(.title3)
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(Palette.prominentFillLabel, Palette.prominentFill)
                    .offset(x: Metrics.spacingBullet, y: Metrics.spacingBullet)
                    .transition(.scale.combined(with: .opacity))
            }
        }
    }
}

#Preview {
    Palette.quietFill
        .frame(width: ShowsViewConstants.serviceLogoSize, height: ShowsViewConstants.serviceLogoSize)
        .chosenMark(true, in: .rect(cornerRadius: ShowsViewConstants.serviceLogoCorner, style: .continuous))
}
