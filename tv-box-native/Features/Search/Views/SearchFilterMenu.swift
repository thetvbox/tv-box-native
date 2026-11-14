import SwiftUI
import TVBoxCore
import TVBoxDesignSystem
import TVBoxSearch

/// The section header's filter menu, open while picking: each service and genre on screen, with how many shows each would leave.
struct SearchFilterMenu: View {
    let options: FacetOptions
    @Binding var filters: [SearchFacet]

    var body: some View {
        Menu {
            section("Streaming On", options.platforms)
            section("Genre", options.genres)
            if !filters.isEmpty {
                Button("Clear Filters", systemImage: SearchViewConstants.Symbol.clear, role: .destructive) {
                    filters = []
                }
                .menuActionDismissBehavior(.enabled)
            }
        } label: {
            Label {
                title
            } icon: {
                Image(systemName: filters.isEmpty ? SearchViewConstants.Symbol.filter : SearchViewConstants.Symbol.filterOn)
            }
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(Palette.accent)
            .frame(minHeight: Metrics.minimumTapTarget)
            .contentShape(.rect)
        }
        .menuActionDismissBehavior(.disabled)
        .buttonStyle(.borderless)
        .accessibilityLabel("Filter")
        .accessibilityValue(filters.isEmpty ? Text("Off") : Text("^[\(filters.count) filter](inflect: true) on"))
        .accessibilityIdentifier(AccessibilityID.Search.filters)
    }

    /// "Filter", or how many filters are on, like a section header's Sort button.
    private var title: Text {
        filters.isEmpty ? Text("Filter") : Text("Filter (\(filters.count))")
    }

    @ViewBuilder private func section(_ title: LocalizedStringKey, _ options: [FacetOption]) -> some View {
        if !options.isEmpty {
            Section(title) {
                ForEach(options) { option in
                    Toggle(isOn: picked(option.facet)) {
                        Text(option.facet.name)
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
    @Previewable @State var model = SearchModel(
        services: AppEnvironment(mode: .uiTest(.watching)).data.search,
        recents: RecentSearches(userID: AppUser.sample().id)
    )
    SearchFilterMenu(options: model.options(for: filters), filters: $filters)
        .task {
            await model.loadFacets()
            await model.loadTrending()
        }
}
