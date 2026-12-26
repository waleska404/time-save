import SwiftUI
import UIKit

enum Theme {
    static let background = dynamic(0xF0F0F7, 0x0D0C15)
    static let card = dynamic(0xFFFFFF, 0x1B1A27)
    static let ink = dynamic(0x1D1A33, 0xF1F0FA)
    static let secondary = dynamic(0x66637A, 0xA4A1B8)
    static let track = dynamic(0xE9E7F6, 0x2C2A3D)
    /// Fills: bars, buttons and the dial.
    static let accent = dynamic(0x5B45E0, 0x6F5AF0)
    /// Text and icons, lighter in dark mode to stay readable.
    static let accentText = dynamic(0x5B45E0, 0xB3A7FF)

    private static let categoryColors = [
        dynamic(0x6A4CE2, 0x9887EF), dynamic(0xF47230, 0xE76624), dynamic(0x257DE0, 0x338CED),
        dynamic(0xF2A600, 0xD28E05), dynamic(0x00B894, 0x00A888), dynamic(0x8E8CA0, 0x7D7B90),
    ]

    static func category(_ index: Int) -> Color {
        categoryColors[index % categoryColors.count]
    }

    private static func dynamic(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark) : UIColor(hex: light) })
    }
}

private extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat(hex >> 16 & 0xFF) / 255,
            green: CGFloat(hex >> 8 & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

struct Card: ViewModifier {
    var padding: CGFloat = 16

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .background(Theme.card, in: .rect(cornerRadius: 26, style: .continuous))
    }
}

extension View {
    func card(padding: CGFloat = 16) -> some View { modifier(Card(padding: padding)) }
}

struct ProgressLine: View {
    var fraction: Double

    var body: some View {
        GeometryReader { proxy in
            Capsule().fill(Theme.track)
            Capsule().fill(Theme.accent)
                .frame(width: proxy.size.width * min(max(fraction, 0), 1))
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}
