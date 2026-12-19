import SwiftUI
import TVBoxDesignSystem

/// An episode's name, or a grey bar in its place while Hide Spoilers holds it back, the way iOS redacts private text.
struct EpisodeName: View {
    let name: String
    let isHidden: Bool

    var body: some View {
        if isHidden {
            // A stand-in the same for every episode, so not even the length of the real name shows.
            Text("Episode name hidden")
                .redacted(reason: .placeholder)
                .accessibilityRepresentation { Text("Episode name hidden to avoid spoilers") }
        } else {
            Text(verbatim: name)
        }
    }
}

#Preview {
    VStack(alignment: .leading) {
        EpisodeName(name: "Good News About Hell", isHidden: false)
        EpisodeName(name: "Woe's Hollow", isHidden: true)
    }
    .font(.headline)
}
