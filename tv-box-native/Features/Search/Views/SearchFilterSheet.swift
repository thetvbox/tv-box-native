import SwiftUI
import TVBoxDesignSystem
import TVBoxSearch

/// The Filter button, then what the search was understood to ask for and the filters on, each a chip that comes off with a tap.
struct SearchFilterBar: View {
    let options: FacetOptions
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
                    ConfirmButton(Text("Done")) { dismiss() }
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

#Preview {
    @Previewable @State var filters: [SearchFacet] = []
    @Previewable @State var model = PreviewSamples.searchModel
    SearchFilterBar(options: model.options(for: filters), filters: $filters)
        .padding()
        .task {
            await model.loadFacets()
            await model.loadTrending()
        }
}
