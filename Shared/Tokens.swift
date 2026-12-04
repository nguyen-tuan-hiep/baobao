import SwiftUI
import CoreText

// The web app's design tokens (src/index.css), each with its light and dark value, so both modes come from one place.

enum Ink {
    static let paper = dyn(0xf2f2f7, 0x000000)
    /// The layer the slide-out menu lies on, a shade off the page so the page edge reads.
    static let backdrop = dyn(0xe6e6eb, 0x0d0d0e)
    static let label = dyn(0x15120f, 0xf5f1e8)
    static let secondary = dyn(0x5f594f, 0xaeaeb2)
    static let tertiary = dyn(0x8a8378, 0x6e6e73)
    static let fill = dyn(0x15120f, 0xf5f1e8, 0.06, 0.08)
    static let separator = dyn(0x15120f, 0xf5f1e8, 0.1, 0.12)
    /// glass-card: white paper by day, a faint lit pane on black at night.
    static let card = dyn(0xffffff, 0x161616)
    static let cardEdge = dyn(0xffffff, 0xffffff, 0, 0.07)
    static let cardShadow = dyn(0x000000, 0x000000, 0.05, 0.45)
    /// ink-pill: the app's one strong button, black by day and cream at night.
    static let pillBG = dyn(0x15120f, 0xf5f1e8)
    static let pillFG = dyn(0xffffff, 0x15120f)
    static let dayOff = dyn(0x15120f, 0xffffff, 0.1, 0.18)
    static let dayRing = dyn(0x15120f, 0xffffff, 0.16, 0.28)
    static let dockBead = dyn(0x15120f, 0xffffff, 0.08, 0.14)
    /// Laid over painted cards at night, so the bright art doesn't glare on a black page.
    static let artDim = dyn(0x000000, 0x000000, 0, 0.18)

    static func dyn(_ light: UInt32, _ dark: UInt32, _ la: CGFloat = 1, _ da: CGFloat = 1) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark, alpha: da) : UIColor(hex: light, alpha: la) })
    }
}

enum Palette {
    // Pastels (--pastel-*), the same in both modes: they are tints that glow tiles wash into the card.
    static let green: UInt32 = 0x9ee8b7, blue: UInt32 = 0xa7daff, lilac: UInt32 = 0xd5cafe, yellow: UInt32 = 0xecd386
    static let pink: UInt32 = 0xffbfd6, peach: UInt32 = 0xfec7a5, sun: UInt32 = 0xffd27a

    static let streak = Color(hex: 0xff9d35)
    /// The "on" colour of switches.
    static let switchOn = Color(hex: 0x4a6fe0)
    /// Lines, bars and fills of the Stats charts.
    static let chart = Ink.dyn(0x46b03f, 0x6cd365)
    static let streakCore = Color(hex: 0xfed756)
    static let streakGradient = LinearGradient(colors: [streakCore, streak], startPoint: .leading, endPoint: .trailing)
    static let good = Ink.dyn(0x1e7a3c, 0x7ff0a1)
    static let ink = Color(hex: 0x15120f)

    /// HSK level pastels 1–6 (--color-level-*).
    private static let levels: [UInt32] = [0xa8e6cf, 0xa7d8ff, 0xc2c4ff, 0xe0bdfb, 0xffb8d9, 0xffaa9a]
    static func levelHex(_ n: Int) -> UInt32 { levels[min(max(n, 1), 6) - 1] }
    static func level(_ n: Int) -> Color { Color(hex: levelHex(n)) }

    /// Tone colours (--color-tone1…5): deep by day, bright at night, both readable as text.
    private static let toneColors = [Ink.dyn(0xc0392b, 0xff9b94), Ink.dyn(0xb45f06, 0xffcb78), Ink.dyn(0x1e7a3c, 0x7ff0a1),
                                     Ink.dyn(0x1f5fb0, 0x9bd6ff), Ink.dyn(0x5f594f, 0xc4c1ba)]
    static func tone(_ n: Int) -> Color { toneColors[min(max(n, 1), 5) - 1] }

    /// Each radical group borrows a level pastel, as on the web (RadicalsPage GROUP_TINT).
    private static let groupLevel = ["people": 5, "body": 6, "mind": 4, "nature": 1, "action": 2, "things": 3]
    static func radicalHex(_ group: String) -> UInt32 { levelHex(groupLevel[group] ?? 3) }
    /// The radical drawn in its tint's ink (--rad-ink): deep by day, bright at night.
    static func radicalInk(_ group: String) -> Color {
        let t = UIColor(hex: radicalHex(group))
        return Color(UIColor { $0.userInterfaceStyle == .dark ? t.shifted(saturation: 1.5, brightness: 1.0) : t.shifted(saturation: 1.9, brightness: 0.52) })
    }
}

// MARK: - Type

enum Fonts {
    /// Nunito (display) and LXGW WenKai GB (hanzi) ship in the app; see tools/build-font.py.
    static func register() {
        for name in ["Nunito-VariableFont_wght", "LXGWWenKaiGB-Baobao"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
    }
}

extension Font {
    /// Headings and numbers (--font-display: Nunito).
    static func display(_ size: CGFloat, _ weight: Font.Weight = .heavy, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("Nunito", size: size, relativeTo: style).weight(weight)
    }
    /// Chinese text (--font-han: LXGW WenKai).
    static func han(_ size: CGFloat, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("LXGW WenKai GB", size: size, relativeTo: style)
    }
}

// MARK: - Colour helpers

extension UIColor {
    convenience init(hex: UInt32, alpha: CGFloat = 1) {
        self.init(red: CGFloat(hex >> 16 & 0xff) / 255, green: CGFloat(hex >> 8 & 0xff) / 255, blue: CGFloat(hex & 0xff) / 255, alpha: alpha)
    }
    func mixed(with other: UIColor, _ t: CGFloat) -> UIColor {
        var (r1, g1, b1, a1, r2, g2, b2, a2): (CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0, 0, 0, 0, 0)
        getRed(&r1, green: &g1, blue: &b1, alpha: &a1); other.getRed(&r2, green: &g2, blue: &b2, alpha: &a2)
        return UIColor(red: r1 + (r2 - r1) * t, green: g1 + (g2 - g1) * t, blue: b1 + (b2 - b1) * t, alpha: a1 + (a2 - a1) * t)
    }
    func shifted(saturation s: CGFloat, brightness b: CGFloat) -> UIColor {
        var (h, sat, bri, a): (CGFloat, CGFloat, CGFloat, CGFloat) = (0, 0, 0, 0)
        getHue(&h, saturation: &sat, brightness: &bri, alpha: &a)
        return UIColor(hue: h, saturation: min(1, sat * s), brightness: min(1, bri * b), alpha: a)
    }
}

extension Color {
    init(hex: UInt32) { self.init(uiColor: UIColor(hex: hex)) }
}
