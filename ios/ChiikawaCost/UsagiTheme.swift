import SwiftUI
import UIKit

enum UsagiTheme {
    static let background = dynamic(light: 0xF8F3EE, dark: 0x241F1C)
    static let surface = dynamic(light: 0xFFFCF9, dark: 0x332B27)
    static let surfaceSoft = dynamic(light: 0xF4ECE6, dark: 0x403530)
    static let text = dynamic(light: 0x49382C, dark: 0xFFF4EC)
    static let mutedText = dynamic(light: 0x8A766A, dark: 0xCDBDB1)
    static let border = dynamic(light: 0xE5DDD5, dark: 0x594A42)
    static let accent = dynamic(light: 0xDAC7B7, dark: 0x907B6C)
    static let accentPink = dynamic(light: 0xE5789B, dark: 0xF39DBA)
    static let accentPinkSoft = dynamic(light: 0xF4E2E8, dark: 0x563440)
    static let danger = dynamic(light: 0xB86868, dark: 0xF0A1A1)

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

    static let cardRadius: CGFloat = 14
    static let panelRadius: CGFloat = 20
    static let controlRadius: CGFloat = 12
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
        let label = configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .animation(.easeOut(duration: 0.16), value: configuration.isPressed)

        Group {
            if #available(iOS 26.0, *) {
                label.glassEffect(.regular.tint(UsagiTheme.accentPink).interactive(), in: .rect(cornerRadius: UsagiTheme.controlRadius))
            } else {
                label.background(UsagiTheme.accentPink.opacity(configuration.isPressed ? 0.72 : 1), in: RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous))
            }
        }
    }
}

struct UsagiSecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        let label = configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundColor(UsagiTheme.text)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .opacity(configuration.isPressed ? 0.72 : 1)

        Group {
            if #available(iOS 26.0, *) {
                label.glassEffect(.regular.interactive(), in: .rect(cornerRadius: UsagiTheme.controlRadius))
            } else {
                label
                    .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous)
                            .stroke(UsagiTheme.border, lineWidth: 1)
                    }
            }
        }
    }
}

extension View {
    /// A single shared surface for controls. Liquid Glass is used on iOS 26+
    /// (including iOS 27), with the existing themed surface retained below it.
    @ViewBuilder
    func usagiGlass(cornerRadius: CGFloat = UsagiTheme.controlRadius, tint: Color? = nil) -> some View {
        if #available(iOS 26.0, *) {
            if let tint {
                self.glassEffect(.regular.tint(tint).interactive(), in: .rect(cornerRadius: cornerRadius))
            } else {
                self.glassEffect(.regular.interactive(), in: .rect(cornerRadius: cornerRadius))
            }
        } else {
            self
                .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .stroke(UsagiTheme.border, lineWidth: 1)
                }
        }
    }
}
