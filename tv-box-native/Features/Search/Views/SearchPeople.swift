import SwiftUI
import TVBoxData
import TVBoxDesignSystem

/// Someone's portrait in a circle, or a figure where TMDB has none.
struct PersonPortrait: View {
    let person: TmdbPerson
    let size: CGFloat

    var body: some View {
        Palette.controlFill
            .overlay {
                RemoteImage(url: TmdbImage.portrait(person.profilePath)) {
                    Image(systemName: SearchViewConstants.Symbol.person)
                        .font(.system(size: size * SearchViewConstants.portraitSymbolShare))
                        .foregroundStyle(Palette.secondaryText)
                }
            }
            .frame(width: size, height: size)
            .clipShape(.circle)
            .accessibilityHidden(true)
    }
}

/// People whose names start with what's typed, like the cast row in the TV app; a tap searches for their shows.
struct SearchPeopleShelf: View {
    let people: [TmdbPerson]
    let onPick: (TmdbPerson) -> Void
    @WideScaledMetric(relativeTo: .footnote) private var size = SearchViewConstants.portraitSize

    var body: some View {
        VStack(alignment: .leading, spacing: Metrics.spacingSmall) {
            SectionHeader(Text("People"))
                .pageMargins()
            Shelf {
                ForEach(people) { person in
                    Button {
                        onPick(person)
                    } label: {
                        VStack(spacing: Metrics.spacingXSmall) {
                            PersonPortrait(person: person, size: size)
                            Text(person.name)
                                .font(.footnote.weight(.semibold))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(width: size)
                    }
                    .buttonStyle(.pressable)
                    .accessibilityLabel(Text(person.name))
                    .accessibilityHint(Text("Shows everything they're in"))
                    .accessibilityIdentifier(AccessibilityID.Search.person(person.id))
                }
            }
        }
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Search.people)
    }
}

/// Who a search named, over their shows: their portrait and what they do.
struct SearchPersonHeader: View {
    let people: [TmdbPerson]
    @ScaledMetric(relativeTo: .title2) private var size = SearchViewConstants.headerPortraitSize

    var body: some View {
        AdaptiveStack(regular: HStackLayout(spacing: Metrics.spacingMedium)) {
            HStack(spacing: -size * SearchViewConstants.portraitOverlap) {
                ForEach(people) { person in
                    PersonPortrait(person: person, size: size)
                }
            }
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(people.map(\.name).formatted(.list(type: .and)))
                    .font(.title2.bold())
                    .fixedSize(horizontal: false, vertical: true)
                if people.count == 1, let work {
                    Text(work).textRole(.meta)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier(AccessibilityID.Search.personHeader)
    }

    /// What they're known for.
    private var work: LocalizedStringKey? {
        switch people.first?.department {
        case "Acting": "Actor"
        case "Directing": "Director"
        case "Writing": "Writer"
        case "Production": "Producer"
        case "Creator": "Creator"
        default: nil
        }
    }
}

#Preview {
    let people = [TmdbPerson(id: 1, name: "Nora Vale", department: "Acting"), TmdbPerson(id: 2, name: "Theo Marsh")]
    VStack(spacing: Metrics.spacingLarge) {
        SearchPersonHeader(people: Array(people.prefix(1)))
            .pageMargins()
        SearchPeopleShelf(people: people) { _ in }
    }
}
