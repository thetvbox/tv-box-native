import SwiftUI

/// A rounded tag for a genre, filter, or choice, the same height everywhere, filled with the accent when it's on.
struct Chip<Content: View>: View {
    private let isSelected: Bool
    private let label: Content
    @Environment(\.dynamicTypeSize) private var typeSize

    init(isSelected: Bool = false, @ViewBuilder label: () -> Content) {
        self.isSelected = isSelected
        self.label = label()
    }

    var body: some View {
        label
            .labelStyle(ChipLabelStyle())
            .font(.subheadline.weight(.semibold))
            // One line, except where the largest text would have to be cut to fit it.
            .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
            .foregroundStyle(isSelected ? Palette.prominentFillLabel : Color.primary)
            .padding(.horizontal, Metrics.chipHorizontalPadding)
            .padding(.vertical, typeSize.isAccessibilitySize ? Metrics.spacingXSmall : 0)
            .frame(minHeight: Metrics.chipHeight)
            .background(isSelected ? Palette.prominentFill : Palette.controlFill, in: shape)
            .contentShape(shape)
    }

    /// A capsule, with tighter corners at the largest text sizes, where a second line would run into its round ends.
    private var shape: AnyShape {
        guard typeSize.isAccessibilitySize else { return AnyShape(.capsule) }
        return AnyShape(.rect(cornerRadius: Metrics.chipWrappedCornerRadius, style: .continuous))
    }
}

/// A chip that's a button: presses dim it, and the tap area grows to the minimum target around the smaller chip.
public struct ChipButtonStyle: ButtonStyle {
    private let isSelected: Bool

    public init(isSelected: Bool = false) {
        self.isSelected = isSelected
    }

    public func makeBody(configuration: Configuration) -> some View {
        Chip(isSelected: isSelected) { configuration.label }
            .opacity(configuration.isPressed ? Metrics.pressedOpacity : 1)
            .frame(minHeight: Metrics.minimumTapTarget)
            .contentShape(.rect)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

public extension ButtonStyle where Self == ChipButtonStyle {
    static var chip: ChipButtonStyle { ChipButtonStyle() }

    static func chip(isSelected: Bool) -> ChipButtonStyle {
        ChipButtonStyle(isSelected: isSelected)
    }
}

/// A chip's symbol before its words, small and close.
private struct ChipLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingTiny) {
            configuration.icon
                .imageScale(.small)
            configuration.title
        }
    }
}

/// The words then a small symbol, for a chip that removes itself, like a filter's ✕.
public struct TrailingSymbolLabelStyle: LabelStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Metrics.spacingTiny) {
            configuration.title
            configuration.icon
                .imageScale(.small)
                .foregroundStyle(Palette.secondaryText)
        }
    }
}

#Preview {
    HStack {
        Button {} label: { Label("Drama", systemImage: "theatermasks") }
            .buttonStyle(.chip)
        Button {} label: { Text(verbatim: "Netflix") }
            .buttonStyle(.chip(isSelected: true))
        Chip { Text(verbatim: "Crime") }
    }
    .padding()
}
