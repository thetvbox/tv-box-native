import SwiftUI

/// A Settings row's title with a spinner at the trailing edge while its action runs, like Software Update's rows.
struct BusyLabel: View {
    let title: LocalizedStringKey
    var systemImage: String?
    let isBusy: Bool

    init(_ title: LocalizedStringKey, systemImage: String? = nil, isBusy: Bool) {
        self.title = title
        self.systemImage = systemImage
        self.isBusy = isBusy
    }

    var body: some View {
        HStack {
            if let systemImage {
                Label(title, systemImage: systemImage)
            } else {
                Text(title)
            }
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
        BusyLabel("Add a Passkey", systemImage: SettingsViewConstants.passkeySymbol, isBusy: true)
        BusyLabel("Sign Out", isBusy: false)
    }
}
