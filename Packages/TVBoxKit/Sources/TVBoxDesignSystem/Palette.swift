import SwiftUI

/// Colours chosen to keep at least 4.5:1 contrast in light and dark appearance.
public nonisolated enum Palette {
    /// Fill behind white labels on prominent buttons.
    public static let prominentFill = dynamic(light: Hex.prominentLight, dark: Hex.prominentDark)

    /// Tint for text and controls on the plain background.
    public static let accent = dynamic(light: Hex.prominentLight, dark: Hex.accentDark)

    /// Replacement for the system secondary style, which falls just short of the contrast minimum.
    public static let secondaryText = dynamic(light: Hex.secondaryLight, dark: Hex.secondaryDark)

    public static let error = dynamic(light: Hex.errorLight, dark: Hex.errorDark)
    public static let success = dynamic(light: Hex.successLight, dark: Hex.successDark)

    private nonisolated enum Hex {
        static let prominentLight = 0x0A4FC4
        static let prominentDark = 0x1F5FD6
        static let accentDark = 0x6CA6FF
        static let secondaryLight = 0x55555A
        static let secondaryDark = 0xB0B0B5
        static let errorLight = 0xB3261E
        static let errorDark = 0xFF8A80
        static let successLight = 0x1B7A32
        static let successDark = 0x6FDC8C
    }

    private static let byteMask = 0xFF
    private static let redShift = 16
    private static let greenShift = 8
    private static let byteMax = 255.0

    private nonisolated static func dynamic(light: Int, dark: Int) -> Color {
        #if canImport(UIKit)
        Color(uiColor: UIColor { traits in
            components(traits.userInterfaceStyle == .dark ? dark : light)
        })
        #else
        Color(red: red(light), green: green(light), blue: blue(light))
        #endif
    }

    private nonisolated static func red(_ hex: Int) -> Double { Double((hex >> redShift) & byteMask) / byteMax }
    private nonisolated static func green(_ hex: Int) -> Double { Double((hex >> greenShift) & byteMask) / byteMax }
    private nonisolated static func blue(_ hex: Int) -> Double { Double(hex & byteMask) / byteMax }

    #if canImport(UIKit)
    private nonisolated static func components(_ hex: Int) -> UIColor {
        UIColor(red: red(hex), green: green(hex), blue: blue(hex), alpha: 1)
    }
    #endif
}
