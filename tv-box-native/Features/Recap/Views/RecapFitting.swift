import SwiftUI

extension EnvironmentValues {
    /// The height a recap page has for its content between its margins, so a page can drop items to stay on one screen.
    @Entry var recapRoom: CGFloat?
}

/// As many of a page's items as fit on one screen, so a short screen like the folded iPhone Duo still turns a page at a time.
struct RecapFitting<Content: View>: View {
    let counts: [Int]
    @ViewBuilder let content: (Int) -> Content
    @Environment(\.recapRoom) private var room
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        // Accessibility sizes keep every item, since those pages scroll freely.
        if let room, room > 0, !typeSize.isAccessibilitySize {
            ViewThatFits(in: .vertical) {
                ForEach(counts, id: \.self) { count in
                    content(count)
                }
            }
            .frame(height: room)
        } else if let most = counts.first {
            content(most)
        }
    }
}

#Preview {
    RecapFitting(counts: [12, 6, 3]) { count in
        VStack(alignment: .leading) {
            ForEach(0..<count, id: \.self) { row in
                Text(verbatim: "Row \(row)").font(.largeTitle)
            }
        }
    }
    .environment(\.recapRoom, 400)
}
