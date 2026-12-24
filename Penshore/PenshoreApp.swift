import SwiftUI

@main
struct PenshoreApp: App {
    var body: some Scene {
        WindowGroup {
            HomeView()
                .tint(Color(uiColor: Theme.ink))
                .preferredColorScheme(.light)
        }
    }
}

/// Onaylanan tasarımdaki renkler.
enum Theme {
    static let ink = UIColor(hex: 0x2456D6)
    static let sun = UIColor(hex: 0xFFD75A)
    static let marker = UIColor(hex: 0xFFCC00).withAlphaComponent(0.4)
    static let soft = UIColor(hex: 0xE9EEFB)
    static let desk = UIColor(hex: 0xE3E3E8)
    static let ground = UIColor(hex: 0xF4F4F7)
    static let line = UIColor(hex: 0xD9D9DE)
    static let text = UIColor(hex: 0x1C1C1E)
    static let secondary = UIColor(hex: 0x63636B)

    static let penColors: [UIColor] = [
        UIColor(hex: 0x1C1C1E), UIColor(hex: 0x2456D6), UIColor(hex: 0xC9202B), UIColor(hex: 0x1B8445)
    ]
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
