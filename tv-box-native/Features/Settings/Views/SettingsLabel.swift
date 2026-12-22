import SwiftUI
import TVBoxDesignSystem

/// A setting's name after its symbol on a coloured tile, as every row in the Settings app has.
struct SettingsLabel: View {
    private let title: LocalizedStringKey
    private let symbol: String
    private let tint: Color

    init(_ title: LocalizedStringKey, symbol: String, tint: Color) {
        self.title = title
        self.symbol = symbol
        self.tint = tint
    }

    var body: some View {
        Label {
            Text(title)
                .foregroundStyle(Color.primary)
        } icon: {
            IconTile(symbol: symbol, tint: tint)
        }
    }
}

#Preview {
    Form {
        SettingsLabel("Hide Spoilers", symbol: SettingsViewConstants.Symbol.spoiler, tint: .indigo)
    }
}
