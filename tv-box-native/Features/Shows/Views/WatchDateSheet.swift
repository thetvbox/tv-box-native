import SwiftUI
import TVBoxDesignSystem

/// A calendar for the day something was watched, up to today.
struct WatchDateSheet: View {
    let title: LocalizedStringKey
    let onSave: (Date) -> Void
    @State private var date = Date.now
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                DatePicker("Date", selection: $date, in: ...Date.now, displayedComponents: .date)
                    .datePickerStyle(.graphical)
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .close) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm) {
                        onSave(date)
                        dismiss()
                    }
                    .accessibilityIdentifier(AccessibilityID.WatchDate.save)
                }
            }
        }
        .presentationDetents([.large])
    }
}

#Preview {
    WatchDateSheet(title: "Watched On") { _ in }
}
