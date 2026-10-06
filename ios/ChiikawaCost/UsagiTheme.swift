import SwiftUI

enum UsagiTheme {
    static let background = Color(hex: 0xF8F3EE)
    static let surface = Color(hex: 0xFFFCF9)
    static let surfaceSoft = Color(hex: 0xF4ECE6)
    static let text = Color(hex: 0x49382C)
    static let mutedText = Color(hex: 0x8A766A)
    static let border = Color(hex: 0xE5DDD5)
    static let accent = Color(hex: 0xDAC7B7)
    static let accentPink = Color(hex: 0xE5789B)
    static let accentPinkSoft = Color(hex: 0xF4E2E8)
    static let danger = Color(hex: 0xB86868)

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
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundColor(.white)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(UsagiTheme.accentPink.opacity(configuration.isPressed ? 0.72 : 1), in: RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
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
            .background(UsagiTheme.surface, in: RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: UsagiTheme.controlRadius, style: .continuous)
                    .stroke(UsagiTheme.border, lineWidth: 1)
            }
            .opacity(configuration.isPressed ? 0.72 : 1)
    }
}

