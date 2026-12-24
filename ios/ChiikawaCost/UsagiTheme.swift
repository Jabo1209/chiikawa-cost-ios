import SwiftUI
import UIKit

enum UsagiTheme {
    static let background = dynamic(light: 0xF3F3F1, dark: 0x151516)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x242426)
    static let surfaceSoft = dynamic(light: 0xECECEA, dark: 0x303033)
    static let text = dynamic(light: 0x161616, dark: 0xFAFAFA)
    static let mutedText = dynamic(light: 0x69696A, dark: 0xBDBDBF)
    static let border = dynamic(light: 0xE5E5E3, dark: 0x404043)
    static let ink = dynamic(light: 0x111111, dark: 0xF5F5F3)
    static let selectionFill = dynamic(light: 0xEAEAEA, dark: 0x39393C)
    static let danger = dynamic(light: 0xA13939, dark: 0xF0A1A1)

    private static func dynamic(light: UInt, dark: UInt) -> Color {
        Color(uiColor: UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(
                red: CGFloat((hex >> 16) & 0xFF) / 255,
                green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255,
                alpha: 1
            )
        })
    }

    static let cardRadius: CGFloat = 18
    static let panelRadius: CGFloat = 20
    static let controlRadius: CGFloat = 16
}

extension Color {
    init(hex: UInt, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

struct UsagiPrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(UsagiTheme.background)
            .padding(.horizontal, 18)
            .padding(.vertical, 11)
            .background(UsagiTheme.ink, in: Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)
    }
}

struct UsagiSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundColor(UsagiTheme.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .usagiSurface(cornerRadius: UsagiTheme.controlRadius)
            .opacity(configuration.isPressed ? 0.7 : 1)
    }
}

extension View {
    func usagiSurface(cornerRadius: CGFloat = UsagiTheme.controlRadius, tint: Color? = nil) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return self
            .background((tint ?? UsagiTheme.surface).shadow(.drop(color: .black.opacity(0.055), radius: 5, y: 3)), in: shape)
            .overlay {
                shape.strokeBorder(UsagiTheme.border, lineWidth: 0.75)
                    .allowsHitTesting(false)
            }
    }
}
