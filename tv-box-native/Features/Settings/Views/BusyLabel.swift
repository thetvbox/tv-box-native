import SwiftUI

/// A Settings row's title with a spinner at the trailing edge while its action runs, like Software Update's rows.
struct BusyLabel<Title: View>: View {
    private let isBusy: Bool
    private let title: Title

    init(isBusy: Bool, @ViewBuilder title: () -> Title) {
        self.isBusy = isBusy
        self.title = title()
    }

    var body: some View {
        HStack {
            title
            Spacer()
            if isBusy {
                ProgressView()
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(isBusy ? Text("In progress") : Text(verbatim: ""))
    }
}

#Preview {
    Form {
        BusyLabel(isBusy: true) { SettingsLabel("Add a Passkey", symbol: SettingsViewConstants.Symbol.passkey, tint: .gray) }
        BusyLabel(isBusy: false) { Text(verbatim: "Sign Out") }
    }
}
