import SwiftUI

/// iOS's own date wheels, since a birth year is one flick away on them and several taps away in the small calendar.
struct BirthdayWheel: View {
    let birthday: Date
    let onPick: (Date) -> Void

    var body: some View {
        DatePicker("Birthday", selection: Binding(get: { birthday }, set: { onPick($0) }), in: ...Date.now, displayedComponents: .date)
            .datePickerStyle(.wheel)
            .labelsHidden()
            .frame(maxWidth: .infinity)
            .accessibilityIdentifier(AccessibilityID.Form.birthday)
    }
}

#Preview {
    @Previewable @State var birthday = Date.now
    Form { BirthdayWheel(birthday: birthday) { birthday = $0 } }
}
