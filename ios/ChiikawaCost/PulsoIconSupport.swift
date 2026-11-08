import SwiftUI
import PulsoIcon

struct PulsoGlyph: View {
    let key: String
    let size: CGFloat
    let solid: Bool
    let accessibilityLabel: String?

    init(_ key: String, size: CGFloat = 24, solid: Bool = false, accessibilityLabel: String? = nil) {
        self.key = key
        self.size = size
        self.solid = solid
        self.accessibilityLabel = accessibilityLabel
    }

    @ViewBuilder
    var body: some View {
        if let icon = PulsoIcon.byKey(key) {
            PulsoIconView(
                icon,
                size: size,
                solid: solid,
                label: accessibilityLabel.map { Text($0) }
            )
        } else {
            Color.clear
                .frame(width: size, height: size)
                .accessibilityHidden(true)
        }
    }
}

struct PulsoLabel: View {
    let title: String
    let iconKey: String
    var iconSize: CGFloat = 16
    var solid = false

    var body: some View {
        Label {
            Text(title)
        } icon: {
            PulsoGlyph(iconKey, size: iconSize, solid: solid)
        }
    }
}
