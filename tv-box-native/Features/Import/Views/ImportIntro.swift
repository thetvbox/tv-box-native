import SwiftUI
import TVBoxDesignSystem
import TVBoxImport

/// What Import Watch History takes and where to find it, with Choose File at the bottom like a setup screen.
struct ImportIntro: View {
    /// Why the last file chosen couldn't be used, if one couldn't.
    let problem: ImportError?
    let onChoose: () -> Void

    var body: some View {
        Form {
            Section {
                VStack(spacing: Metrics.spacingMedium) {
                    Image(systemName: ImportViewConstants.Symbol.hero)
                        .font(.largeTitle)
                        .imageScale(.large)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(Palette.accent)
                        .accessibilityHidden(true)
                    Text("Bring Your History")
                        .font(.title2.weight(.bold))
                        .accessibilityAddTraits(.isHeader)
                    Text("Add the episodes you logged in TV Time or Trakt. Episodes already in TV Box keep their own dates.")
                        .foregroundStyle(Palette.secondaryText)
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .listRowBackground(Color.clear)
            }
            Section {
                source(
                    "TV Time",
                    symbol: ImportViewConstants.Symbol.tvTime,
                    detail: "Choose tracking-prod-records-v2.csv from the data export TV Time sent you."
                )
                source(
                    "Trakt",
                    symbol: ImportViewConstants.Symbol.trakt,
                    detail: "Choose your watched history, a .json file, from Trakt's data export."
                )
            } header: {
                SectionTitle("Where to Find It")
            } footer: {
                if let problem {
                    ErrorText(message: problem.message, alignment: .leading)
                        .accessibilityIdentifier(AccessibilityID.ImportHistory.unreadable)
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            AdaptiveGlassGroup {
                GlassActionButton(
                    title: "Choose File", systemImage: ImportViewConstants.Symbol.chooseFile, style: .prominent, action: onChoose
                )
                    .accessibilityIdentifier(AccessibilityID.ImportHistory.chooseFile)
            }
            .padding(.horizontal, Metrics.spacingLarge)
            .padding(.bottom, Metrics.spacingMedium)
        }
    }

    private func source(_ name: LocalizedStringKey, symbol: String, detail: LocalizedStringKey) -> some View {
        Label {
            VStack(alignment: .leading, spacing: Metrics.spacingTiny) {
                Text(name)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(Palette.secondaryText)
            }
        } icon: {
            Image(systemName: symbol)
                .foregroundStyle(Palette.accent)
        }
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack {
        ImportIntro(problem: .unrecognizedFile) {}
    }
}
