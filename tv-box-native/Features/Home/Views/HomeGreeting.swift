import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxHome

/// What Home opens with, under its title: a hello by name, the day, and how many shows you're watching.
struct HomeGreeting: View {
    let greeting: Greeting
    /// Nobody's before there's an account.
    var name: String?
    /// Left out until Home knows, on the same line as the day so nothing moves when it lands.
    var watching = 0

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
            Text(name.map(greeting.title(name:)) ?? greeting.title)
                .font(.title2.weight(.semibold))
            facts
                .font(.subheadline)
                .foregroundStyle(Palette.secondaryText)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pageMargins()
    }

    private var facts: Text {
        let day = Text(Date.now, format: .dateTime.weekday(.wide).month(.wide).day())
        return watching > 0 ? Text("\(day) · Watching ^[\(watching) show](inflect: true)") : day
    }
}

#Preview {
    HomeGreeting(greeting: .evening, name: PreviewSamples.user.nameForDisplay, watching: 5)
}
