import SwiftUI

/// Every mascot. To add one: a case here and its row in `about`; then its look, a drawing of its own as `Fengfeng`'s, or a branch in `PixelMascot.draw`;
/// its opening in SplashView and its act in PullScene (the compiler asks for both); and its app icons, drawn by `scripts/icons.sh <case>`.
/// The names, the picker, the chat, the poses with their props, the scenes and the icon picker follow from these.
enum Mascot: String, CaseIterable {
    // "pixel" is what installs before it had the first pixel mascot saved as: the elephant took its place.
    case baobao, huhu, fengfeng, miaomiao, xiangxiang = "pixel", gungun, longlong, jiujiu

    /// `note` is for the picker, `who` for the chat's instructions. A flat mascot has a `flat` look; without one it is pixel art.
    /// `crest` is how far a tall crest or tail lifts its middle above the others', as a share of its size.
    struct About { let name, han, note, who, emoji: String; var flat: FlatLook?; var crest: CGFloat = 0 }

    var about: About {
        switch self {
        case .baobao: About(name: "Baobao", han: "包包", note: "The steamed bun", who: "little steamed bun", emoji: "🥟", flat: .baobao)
        case .huhu: About(name: "Huhu", han: "虎虎", note: "The brave tiger", who: "and brave little tiger", emoji: "🐯", flat: .huhu)
        case .fengfeng: About(name: "Fengfeng", han: "凤凤", note: "The fire phoenix", who: "little phoenix", emoji: "🐦‍🔥", flat: .fengfeng, crest: 0.05)
        case .miaomiao: About(name: "Miaomiao", han: "喵喵", note: "The lucky cat", who: "little lucky cat", emoji: "🐱", flat: .miaomiao)
        case .xiangxiang: About(name: "Xiangxiang", han: "象象", note: "The lucky elephant", who: "little pixel elephant", emoji: "🐘")
        case .gungun: About(name: "Gungun", han: "滚滚", note: "The roly-poly panda", who: "little pixel panda", emoji: "🐼")
        case .longlong: About(name: "Longlong", han: "龙龙", note: "The little dragon", who: "little pixel dragon", emoji: "🐲")
        case .jiujiu: About(name: "Jiujiu", han: "九九", note: "The nine-tailed fox", who: "little pixel nine-tailed fox", emoji: "🦊", crest: 0.09)
        }
    }
    var name: String { about.name }
    var flat: FlatLook? { about.flat }
    /// How far down to move it beside a line of text, as a share of its size: its middle, not its box's, is level with the text's.
    var level: CGFloat { about.crest - 0.0375 }
    /// Who it says it is in the chat.
    var persona: String { "\(name) (\(about.han)), a cheerful \(about.who)" }

    /// The one picked in Settings › Appearance. A view that should change with it reads the setting itself, with @AppStorage.
    static var current: Mascot { UserDefaults.standard.string(forKey: Settings.mascot).flatMap(Mascot.init) ?? .baobao }

    /// The alternate app icon for an event ("none" for the everyday one), or nil for the app's own, which is Baobao's.
    func appIcon(_ event: String) -> String? { self == .baobao && event == "none" ? nil : "AppIcon-\(rawValue)-\(event)" }
}

/// What makes a flat mascot itself: each draws all of its own (`own`), in a file by its name, with its face about (100, 105) and its feet at 170,
/// so that every pose, prop and costume fits it. Only Baobao has none: `MascotMark` and `PosedMascot` draw its bun, with the colours here.
struct FlatLook {
    /// How the mascot is at the moment: `sway` (-1 to 1) is where its loop is, `top` stretches what is on its head,
    /// `drop` is how much lower the face sits in a pose, and `warmth` how flame-lit it is (0 to 1).
    struct Moment {
        var sway = 0.0, top = 1.0, drop: CGFloat = 0, warmth = 0.0
        /// A colour as the flame lights it: toward itself multiplied by #ffd59a.
        func lit(_ hex: UInt32) -> Color {
            let k = min(max(warmth, 0), 1), part = { (shift: UInt32, by: Double) in Double((hex >> shift) & 0xff) / 255 * (1 - k * (1 - by)) }
            return Color(red: part(16, 1), green: part(8, 0.835), blue: part(0, 0.604))
        }
    }

    struct Face {
        enum Eyes { case open(dx: CGFloat = 0, dy: CGFloat = 0), wink, happy, shut, squint, sad, starry, cool(up: CGFloat) }
        enum Mouth { case open, smile, o, sad }
        var eyes: Eyes, mouth: Mouth
    }
    /// All of the mascot but its arms; and an arm to a hand, both in the 200-point box.
    struct Own {
        let body: (GraphicsContext, Moment, Face) -> Void
        let arm: (GraphicsContext, Moment, CGPoint) -> Void
        /// The hand of an arm raised by so many radians.
        let hand: (_ left: Bool, _ up: Double) -> CGPoint
    }

    var fur: UInt32 = 0, shade: UInt32 = 0, arm: UInt32 = 0
    var cheek: UInt32 = 0xf8a3a6
    /// Drawn over the body and under the face.
    var over: (GraphicsContext, Moment) -> Void = { _, _ in }
    var own: Own?

    // MARK: Baobao

    static let baobao = FlatLook(fur: 0xfff2de, shade: 0xefbd83, arm: 0xffe6c6, over: { ctx, m in
        if m.drop > 0 { ctx.about(62, 88, turn: -35).fill(Path(ellipseIn: CGRect(x: 49, y: 81, width: 26, height: 14)), with: .color(.white.opacity(0.75))) }
        // The pleated top: five rounded petals fanning out from the knot, stretching from its base.
        let top = ctx.about(100, 62, sy: m.top)
        for turn in [-76.0, -38, 0, 38, 76] {
            top.about(100, 58, turn: turn).fill(Path(roundedRect: CGRect(x: 92.5, y: 60, width: 15, height: 34), cornerRadius: 7.5), with: .color(m.lit(0xf0aa52)))
        }
        top.fill(Path(ellipseIn: CGRect(x: 88, y: 46, width: 24, height: 21)), with: .color(m.lit(0xdc8a35)))
        if m.drop > 0 { top.fill(Path(ellipseIn: CGRect(x: 92, y: 49.5, width: 8, height: 5)), with: .color(.white.opacity(0.5))) }
    })

    static let huhu = FlatLook(own: Own(body: Huhu.body, arm: Huhu.arm, hand: Huhu.hand))
    static let fengfeng = FlatLook(own: Own(body: Fengfeng.body, arm: Fengfeng.wing, hand: Fengfeng.hand))
    static let miaomiao = FlatLook(own: Own(body: Miaomiao.body, arm: Miaomiao.arm, hand: Miaomiao.hand))
}

extension FlatLook.Face.Eyes {
    /// The eyes of a mascot whose `open` one draws an eye about the origin, as seen on the left (the right is mirrored), looking (dx, dy) away; the other looks are lines in its `ink`.
    func draw(_ ctx: GraphicsContext, apart: CGFloat, y: CGFloat, ink: UInt32, open: (_ ctx: GraphicsContext, _ left: Bool, _ dx: CGFloat, _ dy: CGFloat) -> Void) {
        func each(_ art: (GraphicsContext, Bool) -> Void) {
            for left in [true, false] {
                var e = ctx
                e.translateBy(x: left ? 100 - apart : 100 + apart, y: y); e.scaleBy(x: left ? 1 : -1, y: 1)
                art(e, left)
            }
        }
        let arch = "M-11 4Q0 -10 11 4"
        func see(_ dx: CGFloat, _ dy: CGFloat, winking: Bool = false) {
            each { e, left in winking && !left ? e.line(arch, ink, 5) : open(e, left, left ? dx : -dx, dy) }
            // The light is on the same side in both.
            for x in winking ? [100 - apart] : [100 - apart, 100 + apart] { ctx.oval(x + 4 + dx * 0.4, y - 5 + dy * 0.4, 4, 4.4, 0xffffff); ctx.dot(x - 4 + dx * 0.4, y + 5 + dy * 0.4, 2, 0xffffff) }
        }
        switch self {
        case .open(let dx, let dy): see(dx, dy)
        case .wink: see(0, 0, winking: true)
        case .happy: each { e, _ in e.line(arch, ink, 5) }
        case .shut: each { e, _ in e.line("M-11 -1Q0 10 11 -1", ink, 5) }
        case .squint: each { e, _ in e.line("M-10 2H10", ink, 5) }; ctx.shape("M156 66Q150 76 156 80Q162 76 156 66Z", 0x7cc4ff)
        case .sad:
            see(0, 6)
            each { e, _ in e.line("M-13 -17L9 -24", ink, 4) }
            ctx.shape("M62 116Q57 124 62 128Q67 124 62 116Z", 0x7cc4ff)
        case .starry: for x in [100 - apart, 100 + apart] { ctx.fill(Icon.starPath(x, y, 13), with: .color(Palette.streak)) }
        case .cool(let up): MascotMark.sunglasses(ctx, y: up - 14)
        }
    }
}
