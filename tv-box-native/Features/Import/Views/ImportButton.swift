import SwiftUI
import TVBoxDesignSystem
import TVBoxImport

/// The button that brings everything in, asking once about dates when some episodes have none.
struct ImportButton: View {
    let model: ImportModel
    let title: LocalizedStringKey
    let isImporting: Bool
    @State private var askingAboutDates = false
    @State private var choosingDay = false
    @State private var day = Date.now

    var body: some View {
        GlassActionButton(title: title, style: .prominent, isBusy: isImporting) {
            if undatedCount > 0 { askingAboutDates = true } else { save(.dateUnknown) }
        }
        .accessibilityIdentifier(AccessibilityID.ImportHistory.save)
        .confirmationDialog(undatedQuestion, isPresented: $askingAboutDates, titleVisibility: .visible) {
            Button("Mark as Date Unknown") { save(.dateUnknown) }
            Button("Choose a Date…") { choosingDay = true }
        } message: {
            Text("They'll count under Date Unknown in Watch Time, or on the day you choose.")
        }
        .sheet(isPresented: $choosingDay) {
            ImportDayPicker(day: $day, count: undatedCount) { save(.day(day)) }
        }
    }

    private var undatedCount: Int {
        model.review?.undatedCount ?? 0
    }

    /// The dialog's title takes plain text, so the count's grammar is worked out first.
    private var undatedQuestion: Text {
        Text(AttributedString(localized: "No watch date for ^[\(undatedCount) episode](inflect: true)"))
    }

    private func save(_ choice: UndatedChoice) {
        Task { await model.save(undated: choice) }
    }
}

/// The day to give episodes that came without one, on iOS's own calendar.
private struct ImportDayPicker: View {
    @Binding var day: Date
    let count: Int
    let onChoose: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            DatePicker("Watched On", selection: $day, in: ...Date.now, displayedComponents: .date)
                .datePickerStyle(.graphical)
                .padding(.horizontal, Metrics.spacingMedium)
                .navigationTitle("^[\(count) Episode](inflect: true)")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel") { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Import") {
                            dismiss()
                            onChoose()
                        }
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.importOnDay)
                    }
                }
        }
        .presentationDetents([.medium, .large])
    }
}

#Preview {
    ImportButton(model: PreviewSamples.importer, title: "Import 13 Episodes", isImporting: false)
        .padding()
}
