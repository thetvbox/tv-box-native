import SwiftUI

/// A list or form section header in the secondary text color, which keeps its contrast where the system gray falls short.
public struct SectionTitle: View {
    private let text: Text

    public init(_ key: LocalizedStringKey) {
        text = Text(key)
    }

    public init(_ text: Text) {
        self.text = text
    }

    public var body: some View {
        text.foregroundStyle(Palette.secondaryText)
    }
}

#Preview {
    List {
        Section {
            Text(verbatim: "Severance")
        } header: {
            SectionTitle("Watching Now")
        }
    }
}
