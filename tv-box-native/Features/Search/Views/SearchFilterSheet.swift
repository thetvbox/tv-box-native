import SwiftUI
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The Filter button, then what the search was understood to ask for and the filters on, each a chip that comes off with a tap.
struct SearchFilterBar: View {
    let model: SearchModel
    @Binding var filters: [SearchFacet]
    /// What a search in plain words was understood to ask for.
    var terms: [SearchTerm] = []
    var onRemove: (SearchTerm) -> Void = { _ in }
    @State private var showing = false

    var body: some View {
        ChipRow {
            Button {
                showing = true
            } label: {
                Label {
                    title
                } icon: {
                    Image(systemName: filters.isEmpty ? SearchViewConstants.Symbol.filter : SearchViewConstants.Symbol.filterOn)
                }
            }
            .buttonStyle(.chip(isSelected: !filters.isEmpty))
            .accessibilityLabel("Filter")
            .accessibilityValue(filters.isEmpty ? Text("Off") : Text("^[\(filters.count) filter](inflect: true) on"))
            .accessibilityIdentifier(AccessibilityID.Search.filters)
            ForEach(terms) { term in
                Button {
                    onRemove(term)
                } label: {
                    Label(term.title, systemImage: SearchViewConstants.Symbol.remove)
                        .labelStyle(TrailingSymbolLabelStyle())
                }
                .buttonStyle(.chip)
                .accessibilityLabel(Text("Remove \(term.title)"))
            }
            if !filters.isEmpty {
                Button("Clear All", systemImage: SearchViewConstants.Symbol.clear) {
                    filters = []
                }
                .buttonStyle(.chip)
                .accessibilityIdentifier(AccessibilityID.Search.clearFilters)
                ForEach(filters) { facet in
                    Button {
                        filters.removeAll { $0 == facet }
                    } label: {
                        Label(facet.title, systemImage: SearchViewConstants.Symbol.remove)
                            .labelStyle(TrailingSymbolLabelStyle())
                    }
                    .buttonStyle(.chip)
                    .accessibilityLabel(Text("Remove \(facet.title)"))
                }
            }
        }
        .padding(.horizontal, -Metrics.spacingMedium)
        .motionSensitiveAnimation(.snappy, value: filters)
        .motionSensitiveAnimation(.snappy, value: terms)
        .sheet(isPresented: $showing) {
            SearchFilterSheet(model: model, filters: $filters)
        }
    }

    /// "Filter", or how many filters are on.
    private var title: Text {
        filters.isEmpty ? Text("Filter") : Text("Filter (\(filters.count))")
    }
}

/// Every genre and service among the shows on screen, each with how many it would leave, under the posters of what's left.
struct SearchFilterSheet: View {
    let model: SearchModel
    @Binding var filters: [SearchFacet]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let options = model.options(for: filters)
        let shows = model.shows(filteredBy: filters)
        NavigationStack {
            PreviewedForm {
                PosterStrip(shows: shows.prefix(ShowsViewConstants.stripLimit).map(\.ref)) {
                    Text("^[\(shows.count) Show](inflect: true)")
                        .textRole(.meta)
                        .contentTransition(.numericText(value: Double(shows.count)))
                }
            } content: {
                if !options.genres.isEmpty {
                    Section {
                        ChoiceChips(choices: options.genres.map(genreChoice), chosen: chosen) { toggle($0.id, in: options.genres) }
                    } header: {
                        SectionTitle("Genres")
                    }
                }
                if !options.platforms.isEmpty {
                    Section {
                        ServiceChoices(services: options.platforms.map(service), chosen: chosen) { toggle($0.id, in: options.platforms) }
                    } header: {
                        SectionTitle("Services")
                    }
                }
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                if !filters.isEmpty {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Clear All") { filters = [] }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    ConfirmButton(Text("Done")) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: filters)
            .motionSensitiveAnimation(.snappy, value: filters)
        }
    }

    private var chosen: Set<String> { Set(filters.map(\.id)) }

    private func genreChoice(_ option: FacetOption) -> Choice {
        Choice(id: option.id, title: option.facet.title, symbol: option.facet.symbol, matches: option.matches)
    }

    private func service(_ option: FacetOption) -> ServiceOption {
        ServiceOption(id: option.id, name: option.facet.title, logoPath: model.logo(of: option.facet.name), matches: option.matches)
    }

    private func toggle(_ id: String, in options: [FacetOption]) {
        guard let facet = options.first(where: { $0.id == id })?.facet else { return }
        if filters.contains(facet) { filters.removeAll { $0 == facet } } else { filters.append(facet) }
    }
}

#Preview {
    @Previewable @State var filters: [SearchFacet] = []
    @Previewable @State var model = PreviewSamples.searchModel
    SearchFilterBar(model: model, filters: $filters)
        .padding()
        .task {
            await model.loadFacets()
            await model.loadTrending()
        }
}
