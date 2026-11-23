import SwiftUI

/// A page section's bold title, read as a heading, with an optional control such as See All at its trailing edge.
public struct SectionHeader<Trailing: View>: View {
    private let title: Text
    private let trailing: Trailing

    public init(_ title: Text, @ViewBuilder trailing: () -> Trailing) {
        self.title = title
        self.trailing = trailing()
    }

    public var body: some View {
        AdaptiveStack(regular: HStackLayout(alignment: .firstTextBaseline), accessible: VStackLayout(alignment: .leading, spacing: 0)) {
            title
                .textRole(.sectionTitle)
                .accessibilityAddTraits(.isHeader)
                .frame(maxWidth: .infinity, alignment: .leading)
            trailing
        }
    }
}

public extension SectionHeader where Trailing == EmptyView {
    init(_ title: Text) {
        self.init(title) { EmptyView() }
    }
}

#Preview {
    VStack(alignment: .leading, spacing: Metrics.spacingLarge) {
        SectionHeader(Text(verbatim: "Up Next"))
        SectionHeader(Text(verbatim: "Watchlist")) {
            Button(String("See All")) {}
        }
    }
    .padding()
}
