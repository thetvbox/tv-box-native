import SwiftUI
import TVBoxDesignSystem
import TVBoxShell

/// System, Light, and Dark as little phone screens with a check, like Display & Brightness; stacked as rows at accessibility sizes.
struct AppearancePicker: View {
    let store: AppearanceStore
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Metrics.spacingMedium))
            : AnyLayout(HStackLayout(alignment: .top))
        layout {
            ForEach(AppearancePreference.allCases) { choice in
                option(choice)
            }
        }
        .padding(.vertical, Metrics.spacingXSmall)
        .sensoryFeedback(.selection, trigger: store.preference)
    }

    private func option(_ choice: AppearancePreference) -> some View {
        let isSelected = store.preference == choice
        return Button {
            store.choose(choice)
        } label: {
            let label = typeSize.isAccessibilitySize
                ? AnyLayout(HStackLayout(spacing: Metrics.spacingMedium))
                : AnyLayout(VStackLayout(spacing: Metrics.spacingXSmall))
            label {
                ScreenThumbnail(choice: choice)
                    .overlay {
                        RoundedRectangle(cornerRadius: SettingsViewConstants.thumbnailCornerRadius, style: .continuous)
                            .strokeBorder(
                                isSelected ? AnyShapeStyle(Palette.accent) : AnyShapeStyle(.quaternary),
                                lineWidth: isSelected ? SettingsViewConstants.selectedBorder : 1
                            )
                    }
                Text(choice.title)
                    .font(.subheadline)
                Image(systemName: isSelected ? SettingsViewConstants.selected : SettingsViewConstants.unselected)
                    .font(.title3)
                    .foregroundStyle(isSelected ? Palette.accent : Palette.secondaryText)
                    .contentTransition(.symbolEffect(.replace))
            }
            .frame(maxWidth: .infinity, alignment: typeSize.isAccessibilitySize ? .leading : .center)
            .contentShape(.rect)
        }
        .buttonStyle(.borderless)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(choice.title))
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityIdentifier(AccessibilityID.Settings.appearance(choice.rawValue))
    }
}

/// A tiny phone screen drawn in light, dark, or split down the middle for System.
private struct ScreenThumbnail: View {
    let choice: AppearancePreference

    var body: some View {
        ZStack {
            switch choice {
            case .light: screen(dark: false)
            case .dark: screen(dark: true)
            case .system:
                screen(dark: false)
                screen(dark: true).mask(alignment: .trailing) {
                    Rectangle().frame(width: SettingsViewConstants.thumbnailHalfWidth)
                }
            }
        }
        .frame(width: SettingsViewConstants.thumbnailWidth, height: SettingsViewConstants.thumbnailHeight)
        .clipShape(.rect(cornerRadius: SettingsViewConstants.thumbnailCornerRadius, style: .continuous))
        .accessibilityHidden(true)
    }

    private func screen(dark: Bool) -> some View {
        (dark ? Color.black : Color.white)
            .overlay(alignment: .topLeading) {
                VStack(alignment: .leading, spacing: Metrics.spacingBullet) {
                    ForEach(SettingsViewConstants.thumbnailLineWidths, id: \.self) { width in
                        Capsule()
                            .fill(lineColor(dark: dark))
                            .frame(width: width, height: SettingsViewConstants.thumbnailLineHeight)
                    }
                }
                .padding(Metrics.spacingXSmall)
            }
    }

    private func lineColor(dark: Bool) -> Color {
        dark ? Color.white.opacity(SettingsViewConstants.darkLineOpacity) : Color.black.opacity(SettingsViewConstants.lightLineOpacity)
    }
}

extension AppearancePreference {
    var title: LocalizedStringKey {
        switch self {
        case .system: "System"
        case .light: "Light"
        case .dark: "Dark"
        }
    }
}

#Preview {
    List { AppearancePicker(store: AppearanceStore()) }
}
