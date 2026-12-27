import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem
import TVBoxSearch

/// The filter button in a page's bar: a menu of choices that fills in while one is on, with a way back to everything.
private struct FilterMenu<Choices: View>: View {
    let isOn: Bool
    let clear: () -> Void
    @ViewBuilder let choices: Choices

    var body: some View {
        Menu {
            choices
            if isOn {
                Button("Clear Filters", systemImage: ActivityViewConstants.Symbol.clearFilters, action: clear)
                    .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
            }
        } label: {
            Label(
                isOn ? "Filters On" : "Filter",
                systemImage: isOn ? ActivityViewConstants.Symbol.filterOn : ActivityViewConstants.Symbol.filter
            )
        }
        .accessibilityIdentifier(AccessibilityID.Activity.filters)
    }
}

/// A choice made in the filter menu, kept in sight on the page with a ✕ that takes it off.
struct AppliedFilterChip: View {
    let title: Text
    let remove: () -> Void

    var body: some View {
        Button(action: remove) {
            Label { title } icon: { Image(systemName: ActivityViewConstants.Symbol.removeFilter) }
                .labelStyle(TrailingSymbolLabelStyle())
        }
        .buttonStyle(.chip)
        .accessibilityLabel(Text("Remove \(title)"))
        .accessibilityIdentifier(AccessibilityID.Activity.appliedFilter)
        .frame(maxWidth: .infinity, alignment: .leading)
        .transition(.opacity)
    }
}

/// What kind of activity to show, on the bar's filter button.
struct ActivityKindMenu: View {
    let model: ActivityModel

    var body: some View {
        FilterMenu(isOn: model.kind != .everything) {
            model.choose(kind: .everything)
        } choices: {
            Picker("Show", selection: Binding(get: { model.kind }, set: { model.choose(kind: $0) })) {
                ForEach(model.kinds) { kind in
                    Label { kind.title } icon: { Image(systemName: kind.symbol) }
                }
            }
            .pickerStyle(.inline)
        }
    }
}

/// Genres to narrow a page of shows to, on the bar's filter button, each with its symbol.
struct GenreMenu: View {
    let genres: [TmdbGenre]
    let chosen: TmdbGenre?
    let choose: (TmdbGenre?) -> Void

    var body: some View {
        FilterMenu(isOn: chosen != nil) {
            choose(nil)
        } choices: {
            Picker("Genre", selection: Binding(get: { chosen }, set: { choose($0) })) {
                Label("All Genres", systemImage: ActivityViewConstants.Symbol.everything).tag(TmdbGenre?.none)
                ForEach(genres, id: \.id) { genre in
                    Label(genre.name, systemImage: GenreSymbol.name(for: genre)).tag(Optional(genre))
                }
            }
            .pickerStyle(.inline)
        }
    }
}

extension ActivityKind {
    var title: Text {
        switch self {
        case .everything: Text("Everything")
        case .watching: Text("Watching Now")
        case .finished: Text("Finished Shows")
        case .rated: Text("Ratings")
        case .followed: Text("New Follows")
        }
    }

    var symbol: String {
        switch self {
        case .everything: ActivityViewConstants.Symbol.everything
        case .watching: ActivityViewConstants.Symbol.watching
        case .finished: ActivityViewConstants.Symbol.finished
        case .rated: ActivityViewConstants.Symbol.rated
        case .followed: ActivityViewConstants.Symbol.followed
        }
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    NavigationStack {
        AppliedFilterChip(title: model.kind.title) {}
            .toolbar {
                ActivityKindMenu(model: model)
                GenreMenu(genres: [TmdbGenre(id: 35, name: "Comedy")], chosen: nil) { _ in }
            }
    }
    .task { await model.load() }
}
