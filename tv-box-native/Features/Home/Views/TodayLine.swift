import SwiftUI
import TVBoxDesignSystem

/// Today's date under Home's greeting, as on the lock screen.
struct TodayLine: View {
    var body: some View {
        Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.secondaryText)
            .pageMargins()
    }
}

#Preview {
    TodayLine()
}
