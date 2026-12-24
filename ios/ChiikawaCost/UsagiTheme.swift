import SwiftUI
import UIKit

enum UsagiTheme {
    static let background = dynamic(light: 0xF3F3F1, dark: 0x101115)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x212329)
    static let surfaceSoft = dynamic(light: 0xECECEA, dark: 0x30333B)
    static let text = dynamic(light: 0x161616, dark: 0xFAFAFA)
    static let mutedText = dynamic(light: 0x69696A, dark: 0xBABFC9)
    static let border = dynamic(light: 0xE5E5E3, dark: 0x41454F)
    static let ink = dynamic(light: 0x111111, dark: 0xF5F5F3)
    static let selectionFill = dynamic(light: 0xEAEAEA, dark: 0x383D48)
    static let paperLight = dynamic(light: 0xFFFFFF, dark: 0x545966)
    static let paperShade = dynamic(light: 0xD2D1CE, dark: 0x14151B)
    static let received = dynamic(light: 0x096338, dark: 0x68E7A2)
    static let purchased = dynamic(light: 0x924000, dark: 0xFFB665)
    static let unpurchased = dynamic(light: 0xAA245C, dark: 0xFF99C0)
    static let receiveAction = Color(hex: 0x107344)
    static let purchaseAction = Color(hex: 0xAC4D00)
    static let deleteAction = Color(hex: 0xC52835)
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
    func usagiSurface(cornerRadius: CGFloat = UsagiTheme.controlRadius, tint: Color? = nil, elevated: Bool = true) -> some View {
        modifier(UsagiSurface(radius: cornerRadius, tint: tint, elevated: elevated))
    }
}

private struct UsagiSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let radius: CGFloat
    let tint: Color?
    let elevated: Bool

    func body(content: Content) -> some View {
        let dark = scheme == .dark
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)
        let color = tint ?? UsagiTheme.surface
        let depth = dark && tint == nil
        let fill = LinearGradient(colors: depth ? [UsagiTheme.surfaceSoft, color] : [color, color],
                                  startPoint: .topLeading, endPoint: .bottomTrailing)
        let rim = LinearGradient(colors: dark ? [.white.opacity(0.19), .white.opacity(0.045)] : [UsagiTheme.border, UsagiTheme.border],
                                 startPoint: .top, endPoint: .bottom)
        content
            .background {
                shape.fill(fill)
                    .shadow(color: .black.opacity(elevated ? (dark ? 0.32 : 0.055) : 0),
                            radius: dark ? 8 : 5, y: dark ? 5 : 3)
            }
            .overlay {
                shape.strokeBorder(rim, lineWidth: 0.75)
                    .allowsHitTesting(false)
            }
    }
}
