import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxProfile

/// The history filters as a form, the way Mail and Photos filter: rating, genre, decade, country, language, service, and status.
struct HistoryFilterSheet: View {
    let model: ProfileModel
    @Binding var filter: HistoryFilter
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                ratingSection
                let facets = model.historyFacets
                choices("Genre", facets.genres, \.genres) { Text($0) }
                choices("First Aired", facets.decades, \.decades) { Text("\(String($0))s") }
                choices("Country", facets.countries, \.countries) { Text(Locale.current.localizedString(forRegionCode: $0) ?? $0) }
                choices("Language", facets.languages, \.languages) { Text(Locale.current.localizedString(forLanguageCode: $0) ?? $0) }
                choices("Streaming On", facets.platforms, \.platforms) { Text($0) }
                choices("Status", facets.statuses, \.statuses) { Text($0) }
                if model.detailsPhase == .loading {
                    Section { ProgressView("Reading your shows…") }
                }
            }
            .navigationTitle("Filters")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Clear") { filter = HistoryFilter() }
                        .disabled(!filter.isActive)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) { dismiss() }
                }
            }
            .task { await model.loadDetails() }
        }
        // Seven sections of choices need the whole height, and the full sheet keeps the headers clear of what's behind it.
        .presentationDetents([.large])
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

    @ViewBuilder
    private func choices<Value: Hashable>(
        _ title: LocalizedStringKey,
        _ values: [Value],
        _ key: WritableKeyPath<HistoryFilter, Set<Value>>,
        label: @escaping (Value) -> Text
    ) -> some View {
        if !values.isEmpty {
            Section {
                ForEach(values, id: \.self) { value in
                    Toggle(isOn: binding(value, key)) { label(value) }
                }
            } header: {
                SectionTitle(title)
            }
        }
    }

    private func binding<Value: Hashable>(_ value: Value, _ key: WritableKeyPath<HistoryFilter, Set<Value>>) -> Binding<Bool> {
        Binding {
            filter[keyPath: key].contains(value)
        } set: { on in
            if on { filter[keyPath: key].insert(value) } else { filter[keyPath: key].remove(value) }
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
