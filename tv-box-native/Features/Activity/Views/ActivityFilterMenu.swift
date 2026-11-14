import SwiftUI
import TVBoxActivity
import TVBoxCore
import TVBoxData
import TVBoxDesignSystem

/// The feed's filters in a menu that stays open while picking: people with how much is theirs, and the genres of what friends watch.
struct ActivityFilterMenu: View {
    let model: ActivityModel

    var body: some View {
        Menu {
            if model.isFiltering {
                Button("Clear Filters", systemImage: ActivityViewConstants.Symbol.clearFilters) {
                    model.clearFilters()
                }
                .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
            }
            Section("People") {
                ForEach(model.people) { person in
                    Toggle(isOn: picked(person)) {
                        Text(PersonName(person.member).full)
                        Text("^[\(person.count) update](inflect: true)")
                    }
                }
            }
            if !model.genres.isEmpty {
                Section("Genres Being Watched") {
                    ForEach(model.genres) { genre in
                        Toggle(isOn: picked(genre)) {
                            Text(genre.genre.name)
                            Text("^[\(genre.count) show](inflect: true)")
                        }
                    }
                }
            }
        } label: {
            Label(
                model.isFiltering ? "Filters On" : "Filter",
                systemImage: model.isFiltering ? ActivityViewConstants.Symbol.filterOn : ActivityViewConstants.Symbol.filter
            )
        }
        .menuActionDismissBehavior(.disabled)
        .disabled(model.people.isEmpty)
        .accessibilityIdentifier(AccessibilityID.Activity.filters)
    }

    private func picked(_ person: ActivityPerson) -> Binding<Bool> {
        Binding(get: { model.selectedPeople.contains(person.id) }, set: { _ in model.toggle(person: person.id) })
    }

    private func picked(_ genre: ActivityGenre) -> Binding<Bool> {
        Binding(get: { model.selectedGenres.contains(genre.id) }, set: { _ in model.toggle(genre: genre.id) })
    }
}

#Preview {
    @Previewable @State var model = AppEnvironment(mode: .uiTest(.watching)).data.members.activity(for: AppUser.sample().id)
    NavigationStack {
        Text("Activity")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) { ActivityFilterMenu(model: model) }
            }
    }
    .task { await model.load() }
}
