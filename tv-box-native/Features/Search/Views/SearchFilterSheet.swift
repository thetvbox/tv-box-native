import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxSearch

/// The filters on, as chips under the heading with Clear All first, then the Filter button that opens the rest.
struct SearchFilterBar: View {
    let options: FacetOptions
    @Binding var filters: [SearchFacet]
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
        .sheet(isPresented: $showing) {
            SearchFilterSheet(options: options, filters: $filters)
        }
    }

    /// "Filter", or how many filters are on.
    private var title: Text {
        filters.isEmpty ? Text("Filter") : Text("Filter (\(filters.count))")
    }
}

/// Every service and genre on screen as switches in a readable list, each with how many shows it would leave, Clear All at the top.
struct SearchFilterSheet: View {
    let options: FacetOptions
    @Binding var filters: [SearchFacet]
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                section("Streaming On", options.platforms)
                section("Genre", options.genres)
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear All") { filters = [] }
                        .disabled(filters.isEmpty)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", role: .confirm) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: filters)
        }
        .presentationDetents([.medium, .large])
    }

    @ViewBuilder private func section(_ title: LocalizedStringKey, _ options: [FacetOption]) -> some View {
        if !options.isEmpty {
            Section(title) {
                ForEach(options) { option in
                    Toggle(isOn: picked(option.facet)) {
                        Text(option.facet.title)
                        Text("^[\(option.matches) show](inflect: true)")
                    }
                    .disabled(option.matches == 0 && !filters.contains(option.facet))
                }
            }
        }
    }

    private func picked(_ facet: SearchFacet) -> Binding<Bool> {
        Binding {
            filters.contains(facet)
        } set: { on in
            if on { filters.append(facet) } else { filters.removeAll { $0 == facet } }
        }
    }
}

/// The words then a small symbol, for a chip that removes itself.
private struct TrailingSymbolLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingTiny) {
            configuration.title
            configuration.icon
                .imageScale(.small)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    @Previewable @State var filters: [SearchFacet] = []
    @Previewable @State var model = SearchModel(
        services: PreviewSamples.search,
        recents: RecentSearches(userID: PreviewSamples.user.id)
    )
    SearchFilterBar(options: model.options(for: filters), filters: $filters)
        .padding()
        .task {
            await model.loadFacets()
            await model.loadTrending()
        }
}
