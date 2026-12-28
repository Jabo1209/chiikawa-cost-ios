import SwiftUI
import UIKit

enum UsagiTheme {
    static let background = dynamic(light: 0xF3F3F1, dark: 0x181817)
    static let surface = dynamic(light: 0xFFFFFF, dark: 0x232321)
    static let surfaceSoft = dynamic(light: 0xECECEA, dark: 0x2C2C29)
    static let text = dynamic(light: 0x161616, dark: 0xEEEAE2)
    static let mutedText = dynamic(light: 0x69696A, dark: 0xB5B0A6)
    static let border = dynamic(light: 0xE5E5E3, dark: 0x353530)
    static let ink = dynamic(light: 0x111111, dark: 0xEEEAE2)
    static let accent = dynamic(light: 0x111111, dark: 0xD8C79E)
    static let selectionFill = dynamic(light: 0xEAEAEA, dark: 0x38362F)
    static let paperLight = dynamic(light: 0xFFFFFF, dark: 0x3C3B35)
    static let paperShade = dynamic(light: 0xD2D1CE, dark: 0x121211)
    static let bindingEdge = dynamic(light: 0x808080, dark: 0x8A8069)
    static let bindingHighlight = dynamic(light: 0xFFFFFF, dark: 0x8A8069)
    static let mediaBorder = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(white: 1, alpha: 0.06)
            : UIColor(white: 1, alpha: 0.3)
    })
    static let received = dynamic(light: 0x096338, dark: 0xA6BEA3)
    static let purchased = dynamic(light: 0x924000, dark: 0xCFB88E)
    static let unpurchased = dynamic(light: 0xAA245C, dark: 0xC9A6AD)
    static let receiveAction = Color(hex: 0x107344)
    static let purchaseAction = Color(hex: 0xAC4D00)
    static let deleteAction = Color(hex: 0xC52835)
    static let danger = dynamic(light: 0xA13939, dark: 0xD5A5A0)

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

    func usagiSpendingSurface(cornerRadius: CGFloat, tinted: Bool = false) -> some View {
        modifier(UsagiSpendingSurface(radius: cornerRadius, tinted: tinted))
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
        content
            .background {
                shape.fill(color)
                    .shadow(color: .black.opacity(elevated && !dark ? 0.055 : 0),
                            radius: 5, y: 3)
            }
            .overlay {
                shape.strokeBorder(UsagiTheme.border, lineWidth: dark ? 0.5 : 0.75)
                    .allowsHitTesting(false)
            }
    }
}

// Keep the light-mode glass treatment; dark mode uses the same matte cards as the record list.
private struct UsagiSpendingSurface: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    let radius: CGFloat
    let tinted: Bool

    @ViewBuilder
    func body(content: Content) -> some View {
        if scheme == .dark {
            content.usagiSurface(cornerRadius: radius, elevated: false)
        } else if tinted {
            content.glassEffect(.regular.tint(UsagiTheme.ink.opacity(0.12)), in: .rect(cornerRadius: radius))
        } else {
            content.glassEffect(.regular, in: .rect(cornerRadius: radius))
        }
    }
}

struct UsagiSpendingBackground: View {
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        LinearGradient(
            colors: scheme == .dark
                ? [UsagiTheme.background, UsagiTheme.background]
                : [UsagiTheme.background, UsagiTheme.ink.opacity(0.12), UsagiTheme.background],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}
