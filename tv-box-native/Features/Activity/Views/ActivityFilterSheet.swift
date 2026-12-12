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

/// People by face and the genres of what friends watch, as switches in a plain list, Clear All at the top.
struct ActivityFilterSheet: View {
    let model: ActivityModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("People") {
                    ForEach(model.people) { person in
                        Toggle(isOn: picked(person)) {
                            Label {
                                Text(model.displayName(of: person.id, fallback: person.member.username))
                            } icon: {
                                ActorMonogram(id: person.id, model: model, size: ActivityViewConstants.bylineMonogramSize)
                            }
                        }
                    }
                }
                if !model.genres.isEmpty {
                    Section {
                        ForEach(model.genres) { genre in
                            Toggle(genre.genre.name, isOn: picked(genre))
                        }
                    } header: {
                        Text("Genres Being Watched")
                    } footer: {
                        Text("Genres narrow Watching Now.")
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
                    ConfirmButton(Text("Done")) { dismiss() }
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

/// The filters on, as chips over the feed: Clear All first, then each person and genre with a ✕ that takes it off.
struct ActivityFilterChips: View {
    let model: ActivityModel

    var body: some View {
        ChipRow {
            Button("Clear All", systemImage: ActivityViewConstants.Symbol.clearFilters) { model.clearFilters() }
                .buttonStyle(.chip)
                .accessibilityIdentifier(AccessibilityID.Activity.clearChips)
            ForEach(model.people.filter { model.selectedPeople.contains($0.id) }) { person in
                chip(Text(model.displayName(of: person.id, fallback: person.member.username))) { model.toggle(person: person.id) }
            }
            ForEach(model.genres.filter { model.selectedGenres.contains($0.id) }) { genre in
                chip(Text(genre.genre.name)) { model.toggle(genre: genre.id) }
            }
        }
        .motionSensitiveAnimation(.snappy, value: model.selectedPeople.count + model.selectedGenres.count)
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier(AccessibilityID.Activity.appliedFilters)
    }

    private func chip(_ title: Text, remove: @escaping () -> Void) -> some View {
        Button(action: remove) {
            Label { title } icon: { Image(systemName: ActivityViewConstants.Symbol.removeFilter) }
                .labelStyle(TrailingSymbolLabelStyle())
        }
        .buttonStyle(.chip)
        .accessibilityLabel(Text("Remove \(title)"))
    }
}

#Preview("Sheet") {
    @Previewable @State var model = PreviewSamples.activity
    ActivityFilterSheet(model: model)
        .task { await model.load() }
}

#Preview("Chips") {
    @Previewable @State var model = PreviewSamples.activity
    ActivityFilterChips(model: model)
        .task {
            await model.load()
            model.choose(.everyone)
            if let first = model.people.first { model.toggle(person: first.id) }
        }
}
