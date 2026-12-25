import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile
import TVBoxSearch

/// The history filters under the posters of what they leave: rating, genre, service, decade, country, language, and status.
struct HistoryFilterSheet: View {
    let model: ProfileModel
    @Binding var filter: HistoryFilter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let shows = model.history(filteredBy: filter, order: .recent)
        NavigationStack {
            PreviewedForm {
                PosterStrip(shows: shows.prefix(ShowsViewConstants.stripLimit).map(ref)) {
                    Text("^[\(shows.count) Show](inflect: true)")
                        .textRole(.meta)
                        .contentTransition(.numericText(value: Double(shows.count)))
                }
            } content: {
                ratingSection
                facets
                detailsStatus
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if filter.isActive {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Clear All") { filter = HistoryFilter() }
                            .accessibilityIdentifier(AccessibilityID.Profile.filterClear)
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) { dismiss() }
                        .accessibilityIdentifier(AccessibilityID.Profile.filterDone)
                }
            }
            .sensoryFeedback(.selection, trigger: filter)
            .motionSensitiveAnimation(.snappy, value: filter)
            .task { await model.loadDetails() }
        }
    }

    private func ref(_ show: ShowActivity) -> ShowRef {
        ShowRef(id: show.showID, name: show.showName, posterPath: show.showPosterPath)
    }

    private var ratingSection: some View {
        Section {
            Picker("Rated", selection: $filter.rated) {
                Text("Any").tag(RatedFilter.any)
                Text("Rated").tag(RatedFilter.rated)
                Text("Not Rated").tag(RatedFilter.unrated)
            }
            Picker("At Least", selection: $filter.minimumRating) {
                Text("Any").tag(Double?.none)
                ForEach(ProfileViewConstants.minimumRatings, id: \.self) { stars in
                    Text("\(stars, format: .number) Stars").tag(Double?.some(stars))
                }
            }
        } header: {
            SectionTitle("Rating")
        }
    }

    @ViewBuilder private var facets: some View {
        let facets = model.historyFacets
        choices("Genres", facets.genres.map(\.name), \.genres, showsOne: true) { name in
            let symbol = facets.genres.first { $0.name == name }.map { GenreSymbol.name(for: $0) }
            return Choice(id: name, title: name, symbol: symbol)
        }
        if facets.platforms.count > 1 || !filter.platforms.isEmpty {
            Section {
                ServiceChoices(
                    services: facets.platforms.map { ServiceOption(id: $0, name: $0, logoPath: model.serviceLogos[$0]) },
                    chosen: filter.platforms
                ) { filter.platforms.formSymmetricDifference([$0.id]) }
            } header: {
                SectionTitle("Services")
            }
        }
        choices("First Aired", facets.decades, \.decades) { Choice(id: String($0), title: String(localized: "\(String($0))s")) }
        choices("Country", facets.countries, \.countries) {
            Choice(id: $0, title: Locale.current.localizedString(forRegionCode: $0) ?? $0)
        }
        choices("Language", facets.languages, \.languages) {
            Choice(id: $0, title: Locale.current.localizedString(forLanguageCode: $0) ?? $0)
        }
        choices("Status", facets.statuses, \.statuses) { Choice(id: $0, title: $0) }
    }

    @ViewBuilder private var detailsStatus: some View {
        if model.detailsPhase == .loading {
            Section { ProgressView("Reading your shows…") }
        } else if model.detailsPhase == .failed {
            Section {
                Label("Some shows didn't load, so these filters may leave them out.", systemImage: AppSymbols.warning)
                    .foregroundStyle(Palette.secondaryText)
                Button("Try Again") { Task { await model.loadDetails() } }
                    .accessibilityIdentifier(AccessibilityID.Profile.retryDetails)
            }
        }
    }

    /// One kind of choice as chips, left out when the shows have nothing to choose between and none of it is on.
    @ViewBuilder
    private func choices<Value: Hashable>(
        _ title: LocalizedStringKey,
        _ values: [Value],
        _ key: WritableKeyPath<HistoryFilter, Set<Value>>,
        showsOne: Bool = false,
        choice: (Value) -> Choice
    ) -> some View {
        if values.count > 1 || (showsOne && !values.isEmpty) || !filter[keyPath: key].isEmpty {
            let offered = values.map { (value: $0, choice: choice($0)) }
            Section {
                ChoiceChips(
                    choices: offered.map(\.choice),
                    chosen: Set(offered.filter { filter[keyPath: key].contains($0.value) }.map(\.choice.id))
                ) { picked in
                    guard let value = offered.first(where: { $0.choice == picked })?.value else { return }
                    filter[keyPath: key].formSymmetricDifference([value])
                }
            } header: {
                SectionTitle(title)
            }
        }
    }
}

#Preview {
    @Previewable @State var filter = HistoryFilter()
    HistoryFilterSheet(
        model: PreviewSamples.profile,
        filter: $filter
    )
}
