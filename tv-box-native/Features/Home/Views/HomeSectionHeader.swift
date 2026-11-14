import SwiftUI
import TVBoxDesignSystem

/// A bold section title on Home, read by VoiceOver as a heading, with a See All link like the App Store's when there's more.
struct HomeSectionHeader: View {
    let title: LocalizedStringKey
    var seeAll: PeopleRoute?
    var seeAllIdentifier = ""

    init(_ title: LocalizedStringKey, seeAll: PeopleRoute? = nil, seeAllIdentifier: String = "") {
        self.title = title
        self.seeAll = seeAll
        self.seeAllIdentifier = seeAllIdentifier
    }

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title2.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Metrics.spacingSmall)
            if let seeAll {
                NavigationLink(value: seeAll) {
                    Text("See All")
                        .font(.body.weight(.semibold))
                        .frame(minHeight: Metrics.minimumTapTarget)
                        .contentShape(.rect)
                }
                .accessibilityLabel(Text("See All \(Text(title))"))
                .accessibilityIdentifier(seeAllIdentifier)
            }
        }
        .padding(.horizontal, Metrics.spacingMedium)
    }
}

#Preview {
    NavigationStack {
        VStack(alignment: .leading) {
            HomeSectionHeader("Coming Up")
            HomeSectionHeader("Watchlist", seeAll: .watchlist)
        }
    }
}
