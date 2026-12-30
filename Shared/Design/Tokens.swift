import SwiftUI
import CoreText

// Duolingo's palette (Snow, Polar, Swan, Hare, Wolf, Eel; Feather Green, Macaw, Beetle, Fox, Bee, Cardinal), each with its
// light and dark value, so both modes come from one place.

enum Ink {
    static let paper = dyn(0xffffff, 0x131f24)
    /// The layer the slide-out menu lies on, a shade off the page so the page edge reads.
    static let backdrop = dyn(0xf0f0f0, 0x0c1518)
    static let label = dyn(0x4b4b4b, 0xf1f7fb)
    static let secondary = dyn(0x777777, 0xa9bac4)
    static let tertiary = dyn(0xafafaf, 0x6f858f)
    static let fill = dyn(0x4b4b4b, 0xe5f4ff, 0.1, 0.1)
    static let separator = dyn(0xe5e5e5, 0x37464f)
    /// A settings group: it has no outline, so it needs a shade (Polar) to show on the white page.
    static let group = dyn(0xf7f7f7, 0x202f36)
    /// A card's face, and the thick outline and raised lower edge it sits on.
    static let card = dyn(0xffffff, 0x202f36)
    static let cardEdge = dyn(0xe5e5e5, 0x37464f)
    /// The main button: Feather Green.
    static let pillBG = Color(hex: Palette.grass)
    static let pillFG = Color.white
    static let dayOff = dyn(0x15120f, 0xffffff, 0.1, 0.18)
    static let dayRing = dyn(0x15120f, 0xffffff, 0.16, 0.28)

    static func dyn(_ light: UInt32, _ dark: UInt32, _ la: CGFloat = 1, _ da: CGFloat = 1) -> Color {
        Color(UIColor { $0.userInterfaceStyle == .dark ? UIColor(hex: dark, alpha: da) : UIColor(hex: light, alpha: la) })
    }
}

enum Palette {
    // Confetti and the streak ring.
    static let green: UInt32 = 0x89e219, blue: UInt32 = 0x84d8ff, lilac: UInt32 = 0xce82ff
    static let pink: UInt32 = 0xff86d0, sun: UInt32 = 0xffc800

    /// Macaw: what is selected, links, small buttons and banners. The main button is green (Ink.pillBG).
    static let accent: UInt32 = 0x1cb0f6
    /// The accent as small text: pinyin and text buttons.
    static let accentInk = Ink.dyn(0x1899d6, 0x49c0f8)
    /// The accent as a pale face: the chosen tab, the "Up next" tag.
    static let accentWash = Ink.dyn(0xddf4ff, 0x20394a)

    // Vivid colours. On a page: green for progress and the main action, blue for what is selected, the rest only in small pictures.
    // shortcut: white on these is under 3:1, as in Duolingo itself; darken them if the text must pass WCAG.
    static let grass: UInt32 = 0x58cc02, sky: UInt32 = 0x1cb0f6, grape: UInt32 = 0xce82ff
    static let rose: UInt32 = 0xff86d0, teal: UInt32 = 0x00cd9c, indigo: UInt32 = 0x2b70c9, tangerine: UInt32 = 0xff9600, cherry: UInt32 = 0xff4b4b
    /// The darker side a vivid face stands on.
    static func edge(_ face: UInt32) -> Color { Color(uiColor: UIColor(hex: face).shifted(saturation: 1, brightness: 0.83)) }

    static let streak = Color(hex: 0xff9600)
    /// The "on" colour of switches.
    static let switchOn = Color(hex: accent)
    /// Lines, bars and fills of the Stats charts.
    static let chart = Ink.dyn(0x1cb0f6, 0x49c0f8)
    static let streakCore = Color(hex: 0xffc800)
    static let good = Ink.dyn(0x58a700, 0x79d933)
    static let ink = Color(hex: 0x15120f)

    /// Tone colours (--color-tone1…5): deep by day, bright at night, both readable as text.
    private static let toneColors = [Ink.dyn(0xea2b2b, 0xff7878), Ink.dyn(0xe07b00, 0xffb143), Ink.dyn(0x58a700, 0x79d933),
                                     Ink.dyn(0x1899d6, 0x49c0f8), Ink.dyn(0x777777, 0xc4ced4)]
    static func tone(_ n: Int) -> Color { toneColors[min(max(n, 1), 5) - 1] }
}

// MARK: - Type

enum Fonts {
    /// Nunito (display) and LXGW WenKai GB (hanzi, cut down to the characters the app uses) ship in the app.
    static func register() {
        for name in ["Nunito-VariableFont_wght", "LXGWWenKaiGB-Baobao"] {
            if let url = Bundle.main.url(forResource: name, withExtension: "ttf") { CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil) }
        }
    }
    /// Nunito for UIKit (bar titles).
    static func uiKit(_ size: CGFloat, _ weight: UIFont.Weight) -> UIFont {
        UIFont(descriptor: UIFontDescriptor(fontAttributes: [.family: "Nunito", .traits: [UIFontDescriptor.TraitKey.weight: weight]]), size: size)
    }
}

extension Font {
    /// Headings and numbers (--font-display: Nunito).
    static func display(_ size: CGFloat, _ weight: Font.Weight = .heavy, relativeTo style: Font.TextStyle = .title) -> Font {
        .custom("Nunito", size: size, relativeTo: style).weight(weight)
    }
    /// Everything else: the same rounded Nunito at the system's text sizes. A step heavier than the system font would be,
    /// since Nunito draws thinner.
    static func ui(_ style: Font.TextStyle, _ weight: Font.Weight = .semibold) -> Font {
        let size: CGFloat = switch style {
        case .largeTitle: 34; case .title: 28; case .title2: 22; case .title3: 20; case .headline, .body: 17
        case .callout: 16; case .subheadline: 15; case .footnote: 13.5; case .caption: 12.5; default: 11.5
        }
        return .custom("Nunito", size: size, relativeTo: style).weight(weight)
    }
    /// Pinyin, in the system's rounded font: Nunito has no ǐ, ǒ or ǖǘǚǜ, which would stand out in another face.
    static func pinyin(_ style: Font.TextStyle, _ weight: Font.Weight = .bold) -> Font { .system(style, design: .rounded, weight: weight) }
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

    /// A colour in an event's scene: snow, and its shade, turn pale blue on the light theme's white page, where white is lost.
    static func scene(_ hex: UInt32) -> Color {
        switch hex {
        case 0xf4f9fd, 0xeaf4fb: snow
        case 0xc4d8f0, 0xb7d0ee: snowShade
        default: Color(hex: hex)
        }
    }
    private static let snow = Ink.dyn(0xe0ecf7, 0xf0f7fc), snowShade = Ink.dyn(0xb5cee9, 0xbed4ef)
}
