import SwiftUI

/// The streak widget's line and Baobao pose for each weekday.
enum DayTheme: Int, CaseIterable {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday

    /// The study day's weekday (a day runs 4 a.m. to 4 a.m.).
    static func of(_ t: Date) -> DayTheme {
        DayTheme(rawValue: (Calendar.current.component(.weekday, from: t.studyNoon) + 5) % 7)!
    }

    var line: String {
        switch self {
        case .monday: "New week, new words!"
        case .tuesday: "Keep the lantern lit!"
        case .wednesday: "Halfway there!"
        case .thursday: "Time to practice!"
        case .friday: "Fresh out of the steamer!"
        case .saturday: "Weekend brush-up!"
        case .sunday: "Slow and steady Sunday"
        }
    }

    var pose: Pose {
        switch self {
        case .monday: .reading
        case .tuesday: .lantern
        case .wednesday: .fan
        case .thursday: .hello
        case .friday: .steamer
        case .saturday: .brush
        case .sunday: .asleep
        }
    }
}

enum Pose: String { case reading, lantern, fan, hello, steamer, brush, asleep, cheer, searching, play, saved, stats, settings, ai, clock, tones, graduate }

/// Baobao in the flat, big-eyed style, busy with something. `size` is the 200-point body box; props reach outside it,
/// so the view is 1.3 × 1.15 of that, with the box 15% in from the left and 10% from the top.
/// `t` (0 to 1) is where the pose is in its loop: the lantern swings, the brush writes, the fan flutters.
struct PosedBaobao: View {
    let pose: Pose
    let size: CGFloat
    var t = 0.0
    var blink = false
    @AppStorage(Settings.mascot) var mascot = "baobao"

    /// Where the 200-point body box sits in the view, and how big the view is around it.
    static let inset = CGPoint(x: 30, y: 20)
    static func frame(_ size: CGFloat) -> CGSize { CGSize(width: size * 1.3, height: size * 1.15) }
    /// The top of his head (the knot, drawn from y 45) below the view's top: above it is only room for props, steam and
    /// raised arms, which a layout can let reach over what's above.
    static func headroom(_ size: CGFloat) -> CGFloat { (inset.y + knotTop) / 200 * size }
    private static let knotTop: CGFloat = 45

    var body: some View {
        Canvas { ctx, _ in
            ctx.scaleBy(x: size / 200, y: size / 200)
            ctx.translateBy(x: Self.inset.x, y: Self.inset.y)
            Self.draw(pose, in: &ctx, w: sin(2 * .pi * t), t: t, blink: blink)
        }
        .id(mascot)
        .frame(width: Self.frame(size).width, height: Self.frame(size).height)
        .accessibilityHidden(true)
    }

    // MARK: Palette

    private static let shade = Color(hex: 0xefbd83), dough = Color(hex: 0xfff2de), armFill = Color(hex: 0xffe6c6)
    private static let petal = Color(hex: 0xf0aa52), knot = Color(hex: 0xdc8a35), ink = Color(hex: 0x3a2418)
    private static let cheek = Color(hex: 0xff9ea6), mouthFill = Color(hex: 0xb8392f), tongue = Color(hex: 0xff7f7a)
    private static let bun = SVGPath.parse("M28 140C28 88 60 54 100 54C140 54 172 88 172 140C172 160 148 168 100 168C52 168 28 160 28 140Z")
    private static let mouth = SVGPath.parse("M85 130H115Q113 152 100 152Q87 152 85 130Z")

    /// Where the pose is in its loop, for the pixel mascot's bob. shortcut: drawn on one thread at a time; pass it down if that changes.
    nonisolated(unsafe) private static var pixelW = 0.0

    private enum Eyes { case open(dx: CGFloat, dy: CGFloat), wink, happy, sleep }
    private enum Mouth { case open, smile, o }

    static func draw(_ pose: Pose, in ctx: inout GraphicsContext, w: Double, t: Double, blink: Bool) {
        pixelW = w
        func open(_ dx: CGFloat, _ dy: CGFloat) -> Eyes { blink ? .sleep : .open(dx: dx, dy: dy) }
        switch pose {
        case .reading:
            body(&ctx, eyes: open(5 * w, 5), mouth: .smile, arms: [(50, 146, 40), (150, 146, -40)]) { book(&$0) }
        case .lantern:
            body(&ctx, eyes: open(4, -2), mouth: .open, arms: [(46, 140, 18), (150, 100, -150)],
                 back: { $0.fill(circle(178, 104, 44 + 4 * w), with: .color(Color(hex: 0xffd24a).opacity(0.35))) }) { var l = $0.about(178, 62, turn: 7 * w); lantern(&l) }
        case .fan:
            body(&ctx, eyes: .wink, mouth: .open, arms: [(46, 140, 18)]) { var f = $0.about(152, 128, turn: 9 * w); fan(&f); arm(&$0, 164, 132, -30) }
        case .hello:
            body(&ctx, eyes: open(2, 0), mouth: .open, arms: [(46, 140, 18), (164 + 3 * w, 100, -140 + 22 * w)]) { hello(&$0) }
        case .steamer:
            body(&ctx, eyes: .happy, mouth: .open, arms: [(46, 134, 60), (154, 134, -60)], back: { var s = $0.about(100, 40, sx: 1 + 0.12 * w); s.translateBy(x: 0, y: -5 * w); steam(&s) }) { steamer(&$0) }
        case .brush:
            body(&ctx, eyes: open(4 + 2 * w, 4), mouth: .smile, arms: [(46, 140, 18)]) { var b = $0; b.translateBy(x: 5 * w, y: 2 * cos(2 * .pi * t)); stroke(&$0); brush(&b); arm(&b, 158, 146, -20) }
        case .asleep:
            body(&ctx, eyes: .sleep, mouth: .o, arms: [(50, 148, 30), (150, 148, -30)],
                 back: { $0.fill(SVGPath.parse("M8 168Q8 150 30 150H170Q192 150 192 168Q192 186 170 186H30Q8 186 8 168Z"), with: .color(Color(hex: 0xbfcaff))) },
                 hat: { nightcap(&$0) }) { zzz(&$0, t) }
        case .cheer:
            if !PixelMascot.on { confetti(&ctx, t) }
            body(&ctx, eyes: .happy, mouth: .open, arms: [(34, 100 - 4 * w, 140), (166, 100 - 4 * w, -140)]) { medal(&$0, w) }
        case .searching:
            body(&ctx, eyes: open(-5, 2 * w), mouth: .o, arms: [(150, 142, -18)]) { var m = $0; m.translateBy(x: 6 * w, y: 0); magnifier(&m); question(&$0, w) }
        case .play:
            body(&ctx, eyes: open(4 * cos(2 * .pi * t), -7), mouth: .open, arms: [(36, 104 + 6 * w, 130), (164, 104 - 6 * w, -130)]) { juggle($0, t) }
        case .saved:
            body(&ctx, eyes: .happy, mouth: .smile, arms: [(46, 140, 18)]) { hug(&$0, t, w) }
        case .stats:
            body(&ctx, eyes: open(7, 3), mouth: .open, arms: [(46, 140, 18)]) { chart(&$0, t) }
        case .settings:
            body(&ctx, eyes: open(5, -6), mouth: .smile, arms: [(46, 140, 18), (152, 108, -140)], back: { gears($0, t) }) { _ in }
        case .ai:
            body(&ctx, eyes: open(5, -5), mouth: .open, arms: [(46, 140, 18)]) { wand(&$0, t, w) }
        case .clock:
            body(&ctx, eyes: open(6, 2), mouth: .o, arms: [(46, 140, 18)]) { alarm(&$0, t, w) }
        case .graduate:
            body(&ctx, eyes: .happy, mouth: .open, arms: [(46, 140, 18)], hat: { mortarboard($0, w) }) { diploma(&$0, w) }
        case .tones:
            body(&ctx, eyes: .happy, mouth: .open, arms: [(46, 140, 18), (150, 130, -70)]) { tones($0, t) }
        }
    }

    // MARK: Body

    private static func body(_ ctx: inout GraphicsContext, eyes: Eyes, mouth m: Mouth, arms: [(CGFloat, CGFloat, Double)],
                             back: (inout GraphicsContext) -> Void = { _ in }, hat: (inout GraphicsContext) -> Void = { _ in },
                             front: (inout GraphicsContext) -> Void) {
        if PixelMascot.on {
            // The pixel mascot keeps no poses or props: on every page it just breathes and blinks.
            let shut: Bool = if case .sleep = eyes { true } else { false }
            PixelMascot.draw(ctx, eyes: shut ? .closed : .open(), w: pixelW)
            return
        }
        back(&ctx)
        ctx.fill(ellipse(100, 168, 58, 8), with: .color(.black.opacity(0.12)))
        // The dough in its shade, then the lit dough shifted up-left: the shade is the crescent left on the right and bottom.
        ctx.fill(bun, with: .color(shade))
        var lit = ctx
        lit.clip(to: bun)
        lit.translateBy(x: -12, y: -9)
        lit.fill(bun, with: .color(dough))
        var shine = ctx
        shine.translateBy(x: 62, y: 88)
        shine.rotate(by: .degrees(-35))
        shine.fill(ellipse(0, 0, 13, 7), with: .color(.white.opacity(0.75)))
        for turn in [-76.0, -38, 0, 38, 76] {
            var p = ctx
            p.translateBy(x: 100, y: 57)
            p.rotate(by: .degrees(turn))
            p.fill(Path(roundedRect: CGRect(x: -8, y: 2, width: 16, height: 34), cornerRadius: 8), with: .color(petal))
        }
        ctx.fill(ellipse(100, knotTop + 11, 13, 11), with: .color(knot))
        ctx.fill(ellipse(96, 52, 4, 2.5), with: .color(.white.opacity(0.5)))
        hat(&ctx)
        drawEyes(&ctx, eyes)
        for cx in [60.0, 140.0] { ctx.fill(ellipse(cx, 130, 11, 7), with: .color(cheek.opacity(0.85))) }
        drawMouth(&ctx, m)
        for (x, y, r) in arms { arm(&ctx, x, y, r) }
        front(&ctx)
    }

    private static func arm(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ deg: Double) {
        var a = ctx
        a.translateBy(x: x, y: y)
        a.rotate(by: .degrees(deg))
        a.fill(ellipse(0, 0, 13, 16), with: .color(shade))
        a.fill(ellipse(-2, -2, 11, 13.5), with: .color(armFill))
    }

    /// Big whites, dark pupils and a catchlight, the pupils turned by (dx, dy).
    private static func drawEyes(_ ctx: inout GraphicsContext, _ eyes: Eyes) {
        let round = StrokeStyle(lineWidth: 6, lineCap: .round)
        switch eyes {
        case .happy: ctx.stroke(SVGPath.parse("M66 116Q78 100 90 116M110 116Q122 100 134 116"), with: .color(ink), style: round)
        case .sleep: ctx.stroke(SVGPath.parse("M66 112Q78 124 90 112M110 112Q122 124 134 112"), with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        case .open(let dx, let dy):
            for cx in [78.0, 122.0] { eye(&ctx, cx, dx, dy) }
        case .wink:
            eye(&ctx, 78, 0, 0)
            ctx.stroke(SVGPath.parse("M110 114Q122 100 134 114"), with: .color(ink), style: round)
        }
    }

    private static func eye(_ ctx: inout GraphicsContext, _ cx: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
        ctx.fill(ellipse(cx, 108, 17, 20), with: .color(.white))
        ctx.fill(ellipse(cx + dx, 111 + dy, 10, 12), with: .color(ink))
        ctx.fill(circle(cx + dx + 4, 105 + dy, 4.2), with: .color(.white))
    }

    private static func drawMouth(_ ctx: inout GraphicsContext, _ m: Mouth) {
        switch m {
        case .o: ctx.fill(ellipse(100, 138, 5, 6), with: .color(mouthFill))
        case .smile: ctx.stroke(SVGPath.parse("M90 134Q100 143 110 134"), with: .color(ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        case .open:
            ctx.fill(mouth, with: .color(mouthFill))
            var t = ctx
            t.clip(to: mouth)
            t.fill(ellipse(100, 152, 11, 9), with: .color(tongue))
        }
    }

    // MARK: Props

    private static func book(_ ctx: inout GraphicsContext) {
        var b = ctx
        b.translateBy(x: 100, y: 152)
        b.fill(SVGPath.parse("M-50 -16L0 -8L50 -16L50 22L0 30L-50 22Z"), with: .color(Color(hex: 0xd93a46)))
        b.fill(SVGPath.parse("M-46 -20Q-22 -24 -2 -12L-2 22Q-22 12 -46 16Z"), with: .color(.white))
        b.fill(SVGPath.parse("M46 -20Q22 -24 2 -12L2 22Q22 12 46 16Z"), with: .color(Color(hex: 0xf1f3f9)))
        b.stroke(SVGPath.parse("M-38 -10Q-22 -12 -10 -5M-38 -1Q-22 -3 -10 4M-38 8Q-24 6 -14 12M38 -10Q22 -12 10 -5M38 -1Q22 -3 10 4"),
                 with: .color(Color(hex: 0xc5cbe0)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        b.fill(SVGPath.parse("M22 -16V2L28 -3L34 2V-17Z"), with: .color(Color(hex: 0xffc83d)))
    }

    private static func lantern(_ ctx: inout GraphicsContext) {
        let gold = Color(hex: 0xffc83d)
        var l = ctx
        l.translateBy(x: -18, y: 8)
        l.stroke(SVGPath.parse("M166 96L196 54"), with: .color(Color(hex: 0x8a4b2a)), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        l.stroke(SVGPath.parse("M196 54V70"), with: .color(gold), lineWidth: 3)
        l.fill(Path(roundedRect: CGRect(x: 184, y: 68, width: 24, height: 7), cornerRadius: 3), with: .color(gold))
        l.fill(ellipse(196, 96, 22, 24), with: .color(Color(hex: 0xef4136)))
        l.stroke(SVGPath.parse("M196 72Q182 96 196 120M196 72Q210 96 196 120"), with: .color(Color(hex: 0xc42a2a)), lineWidth: 3)
        l.fill(ellipse(188, 88, 5, 9), with: .color(Color(hex: 0xff8a72).opacity(0.7)))
        l.fill(Path(roundedRect: CGRect(x: 184, y: 117, width: 24, height: 7), cornerRadius: 3), with: .color(gold))
        l.stroke(SVGPath.parse("M196 124V140"), with: .color(gold), style: StrokeStyle(lineWidth: 4, lineCap: .round))
    }

    private static func fan(_ ctx: inout GraphicsContext) {
        var f = ctx
        f.translateBy(x: 152, y: 128)
        f.rotate(by: .degrees(-24))
        f.scaleBy(x: 0.9, y: 0.9)
        func sector(_ from: Double, _ to: Double) -> Path {
            Path { p in p.move(to: .zero); p.addArc(center: .zero, radius: 54, startAngle: .degrees(from), endAngle: .degrees(to), clockwise: false); p.closeSubpath() }
        }
        f.fill(sector(214.3, 325.7), with: .color(Color(hex: 0xff5a5f)))
        f.fill(sector(234.5, 305.5), with: .color(Color(hex: 0xff7a7e)))
        for a in [-34.0, -17, 0, 17, 34] {
            let r = a * .pi / 180
            f.stroke(Path { $0.move(to: .zero); $0.addLine(to: CGPoint(x: 54 * sin(r), y: -54 * cos(r))) }, with: .color(Color(hex: 0xffd56b)), lineWidth: 3)
        }
        f.fill(circle(0, 0, 6), with: .color(Color(hex: 0x8a4b2a)))
    }

    private static func hello(_ ctx: inout GraphicsContext) {
        var b = ctx
        b.translateBy(x: 108, y: 14)
        b.scaleBy(x: 0.92, y: 0.92)
        let bubble = SVGPath.parse("M8 0H72Q84 0 84 12V40Q84 52 72 52H34L20 64L22 52H8Q-4 52 -4 40V12Q-4 0 8 0Z")
        b.stroke(bubble, with: .color(Color(hex: 0x5b3a29).opacity(0.18)), lineWidth: 6)
        b.fill(bubble, with: .color(.white))
        b.draw(Text("你好").font(.custom("LXGW WenKai GB", size: 26)).foregroundColor(Color(hex: 0x5b3a29)), at: CGPoint(x: 40, y: 26))
        ctx.stroke(SVGPath.parse("M178 80L188 74M180 94L192 94M176 108L186 114"), with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
    }

    private static func steam(_ ctx: inout GraphicsContext) {
        var s = ctx
        s.translateBy(x: 0, y: 14)
        s.stroke(SVGPath.parse("M74 40Q66 28 74 16Q82 4 74 -8M100 34Q92 22 100 10Q108 -2 100 -14M126 40Q118 28 126 16Q134 4 126 -8"),
                 with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        ctx.fill(Path(CGRect(x: 24, y: 132, width: 152, height: 8)), with: .color(Color(hex: 0xc98a3e)))
    }

    private static func steamer(_ ctx: inout GraphicsContext) {
        let band = Color(hex: 0xd99446)
        ctx.fill(SVGPath.parse("M18 138H182V182Q182 196 166 196H34Q18 196 18 182Z"), with: .color(Color(hex: 0xe9ad5c)))
        ctx.fill(Path(roundedRect: CGRect(x: 14, y: 128, width: 172, height: 20), cornerRadius: 10), with: .color(Color(hex: 0xf6c272)))
        ctx.fill(Path(CGRect(x: 18, y: 160, width: 164, height: 7)), with: .color(band))
        ctx.fill(Path(CGRect(x: 18, y: 178, width: 164, height: 6)), with: .color(band))
        ctx.fill(Path(roundedRect: CGRect(x: 86, y: 168, width: 28, height: 8), cornerRadius: 4), with: .color(Color(hex: 0xc27f35)))
    }

    private static func stroke(_ ctx: inout GraphicsContext) {
        ctx.stroke(SVGPath.parse("M24 186Q60 168 92 180Q124 192 150 174"), with: .color(Color(hex: 0x2b2321).opacity(0.85)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
    }

    private static func brush(_ ctx: inout GraphicsContext) {
        var b = ctx
        b.translateBy(x: 160, y: 150)
        b.rotate(by: .degrees(30))
        b.fill(Path(roundedRect: CGRect(x: -6, y: -70, width: 12, height: 62), cornerRadius: 6), with: .color(Color(hex: 0x9a4f2c)))
        b.fill(Path(roundedRect: CGRect(x: -7, y: -14, width: 14, height: 10), cornerRadius: 3), with: .color(Color(hex: 0xffc83d)))
        b.fill(SVGPath.parse("M-7 -4Q-9 14 0 26Q9 14 7 -4Z"), with: .color(Color(hex: 0x2b2321)))
        b.stroke(circle(0, -74, 5), with: .color(Color(hex: 0xc4423b)), lineWidth: 3)
    }

    private static func nightcap(_ ctx: inout GraphicsContext) {
        ctx.fill(SVGPath.parse("M74 62Q88 18 140 20Q160 22 170 40Q150 34 136 40Q122 46 128 64Z"), with: .color(Color(hex: 0x4f64e8)))
        ctx.fill(SVGPath.parse("M70 62Q100 52 132 64L130 74Q100 64 72 72Z"), with: .color(.white))
        ctx.fill(circle(172, 42, 10), with: .color(.white))
    }

    /// Each z drifts up and fades in turn.
    /// A pixel mascot takes no props, but on a widget its closed eyes alone don't say it is asleep.
    static func snore(_ size: CGFloat) -> some View {
        Canvas { ctx, _ in
            ctx.scaleBy(x: size / 200, y: size / 200)
            ctx.translateBy(x: inset.x, y: inset.y)
            zzz(&ctx, 0)
        }
        .frame(width: frame(size).width, height: frame(size).height)
    }

    private static func zzz(_ ctx: inout GraphicsContext, _ t: Double) {
        for (i, (s, x, y, size)) in [("z", 152.0, 88.0, 22.0), ("z", 168, 66, 28), ("Z", 188, 40, 34)].enumerated() {
            let w = sin(2 * .pi * (t - Double(i) * 0.18))
            var z = ctx
            z.opacity = 0.75 + 0.25 * w
            z.draw(Text(s).font(.display(size, .black)).foregroundColor(Color(hex: 0x9db0ff)), at: CGPoint(x: x, y: y - 5 * w), anchor: .bottomLeading)
        }
    }

    private static func medal(_ ctx: inout GraphicsContext, _ w: Double) {
        // Hung below his smile.
        let m = ctx.about(100, 156, turn: 4 * w)
        m.shape("M88 168L82 200L93 194L100 204L107 194L118 200L112 168Z", 0xef4136)
        m.dot(100, 175, 17, 0xd98a00); m.dot(100, 172.5, 17, 0xffc83d)
        m.fill(Icon.starPath(100, 172.5, 10.5), with: .color(Color(hex: 0xfff3c4)))
    }

    private static func confetti(_ ctx: inout GraphicsContext, _ t: Double) {
        let bits: [(CGFloat, CGFloat, UInt32)] = [(8, 40, 0xff5a52), (40, 12, 0x1fa8f0), (160, 10, 0x9c6bff), (194, 44, 0x46b81f), (-12, 84, 0xffc83d), (212, 88, 0xff63b4)]
        for (i, (x, y, hex)) in bits.enumerated() {
            let w = sin(2 * .pi * (t + Double(i) / 6))
            let c = ctx.about(x, y, turn: Double(i) * 50 + 25 * w)
            c.box(x - 8, y - 4 + 6 * w, 16, 8, 2.5, hex)
        }
    }

    private static func magnifier(_ ctx: inout GraphicsContext) {
        ctx.line("M48 136L34 166", 0x5b2fc4, 11)
        ctx.stroke(circle(62, 108, 30), with: .color(Color(hex: 0x9c6bff)), lineWidth: 9)
        ctx.fill(circle(62, 108, 26), with: .color(.white.opacity(0.25)))
        ctx.line("M46 100Q50 90 60 88", 0xffffff, 5)
        arm(&ctx, 38, 158, 30)
    }

    private static func question(_ ctx: inout GraphicsContext, _ w: Double) {
        let q = ctx.about(176, 50, turn: 10 * w)
        q.line("M160 34Q162 16 178 18Q196 22 190 38Q186 46 176 50V58", 0x9c6bff, 11); q.dot(176, 76, 6.5, 0x9c6bff)
    }

    /// Practice: three word tiles juggled round over his head.
    private static func juggle(_ ctx: GraphicsContext, _ t: Double) {
        let tiles: [(String, UInt32, UInt32)] = [("字", 0x58cc02, 0x58a700), ("词", 0x1cb0f6, 0x1899d6), ("玩", 0xff9600, 0xcd7900)]
        for (i, (s, face, edge)) in tiles.enumerated() {
            let a = 2 * .pi * (t + Double(i) / 3)
            let x = 100 + 80 * cos(a), y = 22 + 26 * sin(a)
            let tile = ctx.about(x, y, turn: 14 * sin(a))
            tile.box(x - 17, y - 13, 34, 34, 9, edge)
            tile.box(x - 17, y - 17, 34, 34, 9, face)
            tile.draw(Text(s).font(.custom("LXGW WenKai GB", size: 22)).foregroundColor(.white), at: CGPoint(x: x, y: y))
        }
    }

    /// Saved: a big gold star hugged close, beating, with sparkles twinkling.
    private static func hug(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        let r = 34 * (1 + 0.06 * w)
        ctx.fill(Icon.starPath(150, 154, r), with: .color(Color(hex: 0xe0a100)))
        ctx.fill(Icon.starPath(150, 150, r), with: .color(Color(hex: 0xffc83d)))
        ctx.fill(Icon.starPath(144, 144, r * 0.32), with: .color(Color(hex: 0xfff3c4)))
        arm(&ctx, 124, 170, 30)
        sparkle(ctx, 196, 104, 11 * twinkle(t, 0), 0xffc83d)
        sparkle(ctx, 112, 96, 8 * twinkle(t, 0.5), 0xff63b4)
    }

    /// Stats: a card of three bars growing and shrinking in turn, which he points at.
    private static func chart(_ ctx: inout GraphicsContext, _ t: Double) {
        ctx.box(126, 112, 92, 84, 14, 0xd9dee6)
        ctx.box(126, 108, 92, 84, 14, 0xffffff)
        let bars: [(CGFloat, UInt32, UInt32)] = [(30, 0x58cc02, 0x58a700), (46, 0x1cb0f6, 0x1899d6), (60, 0xff9600, 0xcd7900)]
        for (i, (base, face, edge)) in bars.enumerated() {
            let h = base * (0.75 + 0.25 * sin(2 * .pi * (t - Double(i) * 0.2)))
            let x = 138 + CGFloat(i) * 24
            ctx.box(x, 180 - h, 18, h, 5, edge)
            ctx.box(x, 180 - h, 18, h - 4, 5, face)
        }
        arm(&ctx, 132, 150, -60)
    }

    /// Settings: two gears turning behind him, one he reaches up to.
    private static func gears(_ ctx: GraphicsContext, _ t: Double) {
        gear(ctx, 178, 70, 28, teeth: 8, turn: 45 * t, 0x8a9bb0, 0x6b7c91)
        gear(ctx, 134, 24, 17, teeth: 6, turn: -60 * t, 0xffc83d, 0xe0a100)
    }

    private static func gear(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, teeth: Int, turn: Double, _ face: UInt32, _ edge: UInt32) {
        for (dy, hex) in [(CGFloat(4), edge), (0, face)] {
            for i in 0..<teeth {
                let tooth = ctx.about(x, y + dy, turn: turn + Double(i) * 360 / Double(teeth))
                tooth.box(x - r * 0.24, y + dy - r * 1.28, r * 0.48, r * 0.6, 3, hex)
            }
            ctx.dot(x, y + dy, r, hex)
        }
        ctx.dot(x, y, r * 0.4, edge)
    }

    /// Chat and AI: a magic wand, its gold star glowing, sparkles twinkling round it.
    private static func wand(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        let bits: [(CGFloat, CGFloat, CGFloat, UInt32)] = [(146, 44, 13, 0xa560f8), (222, 40, 10, 0xff63b4), (116, 20, 8, 0x1cb0f6), (226, 116, 9, 0xa560f8)]
        for (i, (x, y, r, hex)) in bits.enumerated() { sparkle(ctx, x, y, r * twinkle(t, Double(i) / 4), hex) }
        var m = ctx.about(154, 162, turn: 10 * w)
        m.fill(circle(194, 80, 28 + 4 * w), with: .color(Color(hex: 0xffd24a).opacity(0.28)))
        m.line("M156 164L188 100", 0x3d2a7a, 12)
        m.line("M155 161L187 97", 0x7352d6, 8)
        m.line("M161 144L176 114", 0xa58cff, 2.5)
        m.line("M182 108L186 100", 0xffffff, 8)
        let star = m.about(194, 80, turn: 14 * w)
        star.fill(Icon.starPath(194, 84, 23), with: .color(Color(hex: 0xe0a100)))
        star.fill(Icon.starPath(194, 80, 23), with: .color(Color(hex: 0xffc83d)))
        star.fill(Icon.starPath(190, 76, 8), with: .color(Color(hex: 0xfff3c4)))
        arm(&m, 156, 158, -20)
    }

    /// Optimize (when cards come back): an alarm clock, its hand going round, ringing.
    private static func alarm(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        let c = ctx.about(154, 150, turn: 5 * sin(8 * .pi * t))
        c.line("M134 184L126 194M174 184L182 194", 0x8a4b2a, 6)
        c.dot(130, 116, 12, 0xffc83d); c.dot(178, 116, 12, 0xffc83d)
        c.dot(154, 154, 36, 0xc42a2a); c.dot(154, 150, 36, 0xef4136)
        c.dot(154, 150, 28, 0xffffff)
        for (x, y) in [(154.0, 128.0), (176, 150), (154, 172), (132, 150)] { c.dot(x, y, 2.6, 0xc5cbe0) }
        c.line("M154 150L166 157", 0x3a2418, 5)
        c.about(154, 150, turn: 360 * t).line("M154 150V130", 0x3a2418, 4)
        c.dot(154, 150, 4, 0x3a2418)
        var ring = ctx
        ring.opacity = max(0, w)
        ring.line("M112 104L104 96M196 104L204 96", 0xffc83d, 4)
        arm(&ctx, 124, 166, 24)
    }

    /// Pronunciation: the four tones floating up from his song, each in its tone colour.
    private static func tones(_ ctx: GraphicsContext, _ t: Double) {
        let marks: [(String, CGFloat, CGFloat, UInt32)] = [("ā", 150, 92, 0x1cb0f6), ("á", 170, 66, 0x58cc02), ("ǎ", 190, 40, 0xff9600), ("à", 208, 14, 0xff4b4b)]
        for (i, (s, x, y, hex)) in marks.enumerated() {
            let w = sin(2 * .pi * (t - Double(i) * 0.15))
            var m = ctx
            m.opacity = 0.7 + 0.3 * w
            m.draw(Text(s).font(.display(30, .black)).foregroundColor(Color(hex: hex)), at: CGPoint(x: x, y: y - 6 * w), anchor: .bottomLeading)
        }
    }

    /// Lessons: a graduation cap, its tassel swinging.
    private static func mortarboard(_ ctx: GraphicsContext, _ w: Double) {
        ctx.shape("M72 60Q100 46 128 60V72Q100 62 72 72Z", 0x26323a)
        ctx.shape("M100 33L156 49L100 65L44 49Z", 0x26323a)
        ctx.shape("M100 30L156 46L100 62L44 46Z", 0x37464f)
        ctx.line("M100 46L148 50L\(148 + 4 * w) 78", 0xffc83d, 3.5)
        ctx.dot(148 + 4 * w, 80, 5, 0xffc83d)
        ctx.dot(100, 46, 4.5, 0xffc83d)
    }

    /// Lessons: a rolled diploma held up, tied in red.
    private static func diploma(_ ctx: inout GraphicsContext, _ w: Double) {
        let d = ctx.about(160, 122, turn: -35 + 8 * w)
        d.box(130, 116, 60, 20, 10, 0xe3d3b0)
        d.box(130, 112, 60, 20, 10, 0xfff8ea)
        d.box(156, 110, 9, 24, 2, 0xef4136)
        arm(&ctx, 158, 134, -30)
    }

    /// 0 to 1 and back once a loop, `phase` of a loop late.
    private static func twinkle(_ t: Double, _ phase: Double) -> CGFloat { 0.5 + 0.5 * sin(2 * .pi * (t + phase)) }

    /// A four-pointed sparkle of radius `r`.
    private static func sparkle(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32) {
        guard r > 0.5 else { return }
        let q = r * 0.25
        ctx.fill(Path { p in
            p.move(to: CGPoint(x: x, y: y - r))
            p.addQuadCurve(to: CGPoint(x: x + r, y: y), control: CGPoint(x: x + q, y: y - q))
            p.addQuadCurve(to: CGPoint(x: x, y: y + r), control: CGPoint(x: x + q, y: y + q))
            p.addQuadCurve(to: CGPoint(x: x - r, y: y), control: CGPoint(x: x - q, y: y + q))
            p.addQuadCurve(to: CGPoint(x: x, y: y - r), control: CGPoint(x: x - q, y: y - q))
        }, with: .color(Color(hex: hex)))
    }

    // MARK: Shapes

    private static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }
    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }
}
