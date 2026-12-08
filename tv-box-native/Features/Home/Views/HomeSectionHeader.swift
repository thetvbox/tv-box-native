import SwiftUI
import TVBoxDesignSystem

/// A bold section title, read by VoiceOver as a heading; with more to see, the title itself opens it, a chevron after it, as in Music.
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
        Group {
            if let seeAll {
                NavigationLink(value: seeAll) {
                    HStack(alignment: .firstTextBaseline, spacing: Metrics.spacingTiny) {
                        Text(title)
                        Image(systemName: HomeViewConstants.Symbol.seeAll)
                            .font(TextRole.sectionTitle.font)
                            .imageScale(.small)
                            .foregroundStyle(Palette.secondaryText)
                    }
                    .textRole(.sectionTitle)
                    .frame(minHeight: Metrics.minimumTapTarget)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(.isHeader)
                .accessibilityHint(Text("Shows all of them."))
                .accessibilityIdentifier(seeAllIdentifier)
            } else {
                SectionHeader(Text(title))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, Metrics.spacingMedium)
    }
}

#Preview {
    NavigationStack {
        VStack(alignment: .leading) {
            HomeSectionHeader("Airing Soon")
            HomeSectionHeader("Watchlist", seeAll: .watchlist)
        }
    }
}
