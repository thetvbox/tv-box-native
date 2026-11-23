import SwiftUI
import TVBoxActivity
import TVBoxData
import TVBoxDesignSystem

/// The feed's filter button, filled while filters are on, opening the filters in a sheet like Mail's.
struct ActivityFilterButton: View {
    let model: ActivityModel
    @State private var showing = false

    var body: some View {
        Button {
            showing = true
        } label: {
            Label(
                model.isFiltering ? "Filters On" : "Filter",
                systemImage: model.isFiltering ? ActivityViewConstants.Symbol.filterOn : ActivityViewConstants.Symbol.filter
            )
        }
        .disabled(model.people.isEmpty)
        .accessibilityIdentifier(AccessibilityID.Activity.filters)
        .sheet(isPresented: $showing) {
            ActivityFilterSheet(model: model)
        }
    }
}

/// People and the genres of what friends watch as switches in a readable list, each with how much is theirs, Clear All at the top.
struct ActivityFilterSheet: View {
    let model: ActivityModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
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
            }
            .navigationTitle("Filter")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Clear All") { model.clearFilters() }
                        .disabled(!model.isFiltering)
                        .accessibilityIdentifier(AccessibilityID.Activity.clearFilters)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done", role: .confirm) { dismiss() }
                }
            }
            .sensoryFeedback(.selection, trigger: model.selectedPeople.count + model.selectedGenres.count)
        }
        .presentationDetents([.medium, .large])
    }

    private func picked(_ person: ActivityPerson) -> Binding<Bool> {
        Binding(get: { model.selectedPeople.contains(person.id) }, set: { _ in model.toggle(person: person.id) })
    }

    private func picked(_ genre: ActivityGenre) -> Binding<Bool> {
        Binding(get: { model.selectedGenres.contains(genre.id) }, set: { _ in model.toggle(genre: genre.id) })
    }
}

#Preview {
    @Previewable @State var model = PreviewSamples.activity
    ActivityFilterSheet(model: model)
        .task { await model.load() }
}
