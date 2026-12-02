import SwiftUI

/// The streak widget's look for each weekday: its gradient, its line, and which Baobao pose it shows.
/// Drawn from design/widgets/index.html; the numbers below are that page's 200-point Baobao box.
enum DayTheme: Int, CaseIterable {
    case monday, tuesday, wednesday, thursday, friday, saturday, sunday

    /// The study day's weekday (a day runs 4 a.m. to 4 a.m.).
    static func of(_ t: Date) -> DayTheme {
        DayTheme(rawValue: (Calendar.current.component(.weekday, from: t.studyNoon) + 5) % 7)!
    }

    var colors: [Color] {
        switch self {
        case .monday: [Color(hex: 0x3fd0ff), Color(hex: 0x1488dc)]
        case .tuesday: [Color(hex: 0xff6b5b), Color(hex: 0xcf2638)]
        case .wednesday: [Color(hex: 0xc98bff), Color(hex: 0x7444f5)]
        case .thursday: [Color(hex: 0xffbc3a), Color(hex: 0xff7300)]
        case .friday: [Color(hex: 0x7be034), Color(hex: 0x2b9e00)]
        case .saturday: [Color(hex: 0xff83ba), Color(hex: 0xdc347f)]
        case .sunday: [Color(hex: 0x3f50bd), Color(hex: 0x10174d)]
        }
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

    /// On Thursday's orange the usual orange flame disappears, so it burns white.
    var lightFlame: Bool { self == .thursday }
    var night: Bool { self == .sunday }
}

/// The streak flame: an orange (or white) outer flame around a yellow core, in a 26×30 box.
struct StreakFlame: View {
    var light = false
    private static let outer = SVGPath.parse("M13 1C14.6 6.4 20.6 9.6 22.7 15.6C25.2 22.3 20.2 29 13 29C5.8 29 .8 23 2.8 16.3C3.9 12.9 6.3 10.9 7.6 9.7C7.9 12.3 9 14 10.4 14.6C10 9.6 11.2 4.8 13 1Z")
    private static let core = SVGPath.parse("M13 14C14.3 17.2 17.9 18.6 17.9 22.6C17.9 25.4 15.7 27.4 13 27.4C10.3 27.4 8.1 25.4 8.1 22.6C8.1 19.7 10.8 17.8 13 14Z")
    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 26, y: size.height / 30)
            ctx.fill(Self.outer, with: .color(light ? .white : Color(hex: 0xff9600)))
            ctx.fill(Self.core, with: .color(Color(hex: 0xffd43b)))
        }
        .aspectRatio(26 / 30, contentMode: .fit)
    }
}

/// Baobao in the flat, big-eyed style of the widgets, posed for one weekday. `size` is the 200-point body box;
/// props reach outside it, so the view is 1.3 × 1.15 of that, with the box 15% in from the left and 10% from the top.
struct DayBaobao: View {
    let day: DayTheme
    let size: CGFloat

    var body: some View {
        Canvas { ctx, _ in
            ctx.scaleBy(x: size / 200, y: size / 200)
            ctx.translateBy(x: 30, y: 20)
            Self.draw(day, in: &ctx)
        }
        .frame(width: size * 1.3, height: size * 1.15)
        .accessibilityHidden(true)
    }

    // MARK: Palette

    private static let shade = Color(hex: 0xefbd83), dough = Color(hex: 0xfff2de), armFill = Color(hex: 0xffe6c6)
    private static let petal = Color(hex: 0xf0aa52), knot = Color(hex: 0xdc8a35), ink = Color(hex: 0x3a2418)
    private static let cheek = Color(hex: 0xff9ea6), mouthFill = Color(hex: 0xb8392f), tongue = Color(hex: 0xff7f7a)
    private static let bun = SVGPath.parse("M28 140C28 88 60 54 100 54C140 54 172 88 172 140C172 160 148 168 100 168C52 168 28 160 28 140Z")
    private static let mouth = SVGPath.parse("M85 130H115Q113 152 100 152Q87 152 85 130Z")

    private enum Eyes { case open(dx: CGFloat, dy: CGFloat), wink, happy, sleep }
    private enum Mouth { case open, smile, o }

    private static func draw(_ day: DayTheme, in ctx: inout GraphicsContext) {
        switch day {
        case .monday:
            body(&ctx, eyes: .open(dx: 0, dy: 5), mouth: .smile, arms: [(50, 146, 40), (150, 146, -40)]) { book(&$0) }
        case .tuesday:
            body(&ctx, eyes: .open(dx: 4, dy: -2), mouth: .open, arms: [(46, 140, 18), (150, 100, -150)],
                 back: { $0.fill(circle(178, 104, 44), with: .color(Color(hex: 0xffd24a).opacity(0.35))) }) { lantern(&$0) }
        case .wednesday:
            body(&ctx, eyes: .wink, mouth: .open, arms: [(46, 140, 18)]) { fan(&$0); arm(&$0, 164, 132, -30) }
        case .thursday:
            body(&ctx, eyes: .open(dx: 2, dy: 0), mouth: .open, arms: [(46, 140, 18), (164, 100, -140)]) { hello(&$0) }
        case .friday:
            body(&ctx, eyes: .happy, mouth: .open, arms: [(46, 134, 60), (154, 134, -60)], back: { steam(&$0) }) { steamer(&$0) }
        case .saturday:
            body(&ctx, eyes: .open(dx: 4, dy: 4), mouth: .smile, arms: [(46, 140, 18)]) { brush(&$0); arm(&$0, 158, 146, -20) }
        case .sunday:
            body(&ctx, eyes: .sleep, mouth: .o, arms: [(50, 148, 30), (150, 148, -30)],
                 back: { $0.fill(SVGPath.parse("M8 168Q8 150 30 150H170Q192 150 192 168Q192 186 170 186H30Q8 186 8 168Z"), with: .color(Color(hex: 0xe7ecff))) },
                 hat: { nightcap(&$0) }) { zzz(&$0) }
        }
    }

    // MARK: Body

    private static func body(_ ctx: inout GraphicsContext, eyes: Eyes, mouth m: Mouth, arms: [(CGFloat, CGFloat, Double)],
                             back: (inout GraphicsContext) -> Void = { _ in }, hat: (inout GraphicsContext) -> Void = { _ in },
                             front: (inout GraphicsContext) -> Void) {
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
        ctx.fill(ellipse(100, 56, 13, 11), with: .color(knot))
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
        b.fill(SVGPath.parse("M8 0H72Q84 0 84 12V40Q84 52 72 52H34L20 64L22 52H8Q-4 52 -4 40V12Q-4 0 8 0Z"), with: .color(.white))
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

    private static func brush(_ ctx: inout GraphicsContext) {
        ctx.stroke(SVGPath.parse("M24 186Q60 168 92 180Q124 192 150 174"), with: .color(Color(hex: 0x2b2321).opacity(0.85)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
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

    private static func zzz(_ ctx: inout GraphicsContext) {
        for (s, x, y, size) in [("z", 152.0, 88.0, 22.0), ("z", 168, 66, 28), ("Z", 188, 40, 34)] {
            ctx.draw(Text(s).font(.display(size, .black)).foregroundColor(Color(hex: 0xcdd6ff)), at: CGPoint(x: x, y: y), anchor: .bottomLeading)
        }
    }

    // MARK: Shapes

    private static func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }
    private static func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }
}
