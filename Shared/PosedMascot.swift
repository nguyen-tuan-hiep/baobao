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

enum Pose: String, CaseIterable { case reading, lantern, fan, hello, steamer, brush, asleep, cheer, searching, play, saved, stats, settings, ai, clock, tones, graduate, goal, cards, paint, headphones, robot, key, sync, backup }

/// The mascot busy with something. `size` is the 200-point body box; props reach outside it,
/// so the view is 1.3 × 1.15 of that, with the box 15% in from the left and 10% from the top.
/// `t` (0 to 1) is where the pose is in its loop: the lantern swings, the brush writes, the fan flutters.
/// A pose is drawn once, flat, for every mascot: a pixel one holds the same props, made into pixels.
struct PosedMascot: View {
    let pose: Pose
    let size: CGFloat
    var t = 0.0
    var blink = false
    @AppStorage(Settings.mascot) var mascot = Mascot.baobao

    /// Where the 200-point body box sits in the view, and how big the view is around it.
    static let inset = CGPoint(x: 30, y: 20)
    static func frame(_ size: CGFloat) -> CGSize { CGSize(width: size * 1.3, height: size * 1.15) }
    /// The top of his head (the knot, drawn from y 45) below the view's top: above it is only room for props, steam and
    /// raised arms, which a layout can let reach over what's above.
    static func headroom(_ size: CGFloat) -> CGFloat { (inset.y + knotTop) / 200 * size }
    private static let knotTop: CGFloat = 45

    var body: some View {
        Group {
            if mascot.flat != nil { stage { draw(&$0) } } else {
                let props = pixelProps
                ZStack {
                    if let props { Image(decorative: props.back, scale: 1).interpolation(.none).resizable() }
                    stage { part(.mascot).draw(&$0) }
                    if let props { Image(decorative: props.front, scale: 1).interpolation(.none).resizable() }
                }
            }
        }
        .id(mascot)
        .frame(width: Self.frame(size).width, height: Self.frame(size).height)
        .accessibilityHidden(true)
    }

    private func stage(_ draw: @escaping (inout GraphicsContext) -> Void) -> some View {
        Canvas { ctx, _ in
            ctx.scaleBy(x: size / 200, y: size / 200)
            ctx.translateBy(x: Self.inset.x, y: Self.inset.y)
            draw(&ctx)
        }
    }

    // MARK: Pixels

    /// With a pixel mascot the pose is drawn in three goes: what is behind it, itself, and what it wears and holds.
    private enum Part { case whole, back, mascot, front }
    private var part = Part.whole
    private func part(_ part: Part) -> PosedMascot { var p = self; p.part = part; return p }
    private var pixel: Bool { part != .whole }
    /// A cell of the props, half a block of the mascot. The view is 52 by 46 of them.
    private static let cell: CGFloat = 5
    /// The body's own space, which a held prop may have turned or moved: an arm starts from its shoulder there.
    private final class Space { var transform = CGAffineTransform.identity }
    private let space = Space()

    init(pose: Pose, size: CGFloat, t: Double = 0, blink: Bool = false) { self.pose = pose; self.size = size; self.t = t; self.blink = blink }

    /// The props behind the mascot and in front of it, both out of one small picture.
    private var pixelProps: (back: CGImage, front: CGImage)? {
        let view = Self.frame(200), k = CGFloat(PixelArt.samples) / Self.cell, one = CGSize(width: view.width * k, height: view.height * k)
        let r = ImageRenderer(content: Canvas { ctx, _ in
            for (i, p) in [Part.back, .front].enumerated() {
                var c = ctx
                c.translateBy(x: CGFloat(i) * one.width, y: 0)
                c.clip(to: Path(CGRect(origin: .zero, size: one)))
                c.scaleBy(x: k, y: k); c.translateBy(x: Self.inset.x, y: Self.inset.y)
                part(p).draw(&c)
            }
        }.frame(width: one.width * 2, height: one.height))
        r.scale = 1
        guard let all = r.cgImage.flatMap(PixelArt.pixelated), let back = all.cropping(to: CGRect(x: 0, y: 0, width: all.width / 2, height: all.height)),
              let front = all.cropping(to: CGRect(x: all.width / 2, y: 0, width: all.width / 2, height: all.height)) else { return nil }
        return (back, front)
    }

    /// The words a pixel mascot shows are put pixel by pixel: `PixelArt.words` has each. `at` is the middle, or the bottom left corner.
    private func say(_ ctx: GraphicsContext, _ s: String, _ font: Font, _ hex: UInt32, at p: CGPoint, corner: Bool = false) {
        if pixel, let rows = PixelArt.words[s] {
            let w = CGFloat(rows[0].count) * Self.cell, h = CGFloat(rows.count) * Self.cell
            // On the cells of the picture it is made into, or its thin strokes fall between two and are lost.
            let step = CGFloat(PixelArt.samples), k = step / Self.cell, at = CGPoint(x: corner ? p.x : p.x - w / 2, y: corner ? p.y - h : p.y - h / 2).applying(ctx.transform)
            var c = ctx
            c.transform = CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: (at.x / step).rounded() * step, ty: (at.y / step).rounded() * step)
            return PixelArt.cells(c, rows[...], x: 0, y: 0, cell: Self.cell, ink: hex)
        }
        ctx.draw(Text(s).font(font).foregroundColor(Color(hex: hex)), at: p, anchor: corner ? .bottomLeading : .center)
    }

    // MARK: Palette

    private static let ink = Color(hex: 0x3a2418), mouthFill = Color(hex: 0xb8392f), tongue = Color(hex: 0xff7f7a)
    private static let bun = SVGPath.parse("M28 140C28 88 60 54 100 54C140 54 172 88 172 140C172 160 148 168 100 168C52 168 28 160 28 140Z")
    private static let mouth = SVGPath.parse("M85 130H115Q113 152 100 152Q87 152 85 130Z")

    private enum Eyes { case open(dx: CGFloat, dy: CGFloat), wink, happy, sleep }
    private enum Mouth { case open, smile, o }

    private var w: Double { sin(2 * .pi * t) }

    private func draw(_ ctx: inout GraphicsContext) {
        let w = w, t = t
        func open(_ dx: CGFloat, _ dy: CGFloat) -> Eyes { blink ? .sleep : .open(dx: dx, dy: dy) }
        switch pose {
        case .reading:
            body(&ctx, eyes: open(5 * w, 5), mouth: .smile, arms: []) { book(&$0); arm(&$0, 48, 156, 14); arm(&$0, 152, 156, -14) }
        case .lantern:
            body(&ctx, eyes: open(4, -2), mouth: .open, arms: [Self.rest],
                 back: { $0.fill(circle(178, 104, 44 + 4 * w), with: .color(Color(hex: 0xffd24a).opacity(0.35))) }) { var l = $0.about(178, 62, turn: 7 * w); lantern(&l); arm(&l, 151, 103, -140) }
        case .fan:
            body(&ctx, eyes: .wink, mouth: .open, arms: [Self.rest]) { var f = $0.about(152, 128, turn: 9 * w); fan(&f); arm(&$0, 164, 132, -30) }
        case .hello:
            body(&ctx, eyes: open(2, 0), mouth: .open, arms: [Self.rest, (160 + 3 * w, 100, -140 + 22 * w)]) { hello(&$0) }
        case .steamer:
            body(&ctx, eyes: .happy, mouth: .open, arms: [], back: { var s = $0.about(100, 40, sx: 1 + 0.12 * w); s.translateBy(x: 0, y: -5 * w); steam(&s) }) { steamer(&$0); arm(&$0, 46, 128, 8); arm(&$0, 154, 128, -8) }
        case .brush:
            body(&ctx, eyes: open(4 + 2 * w, 4), mouth: .smile, arms: [Self.rest]) { var b = $0; b.translateBy(x: 5 * w, y: 2 * cos(2 * .pi * t)); stroke(&$0); brush(&b); arm(&b, 158, 146, -20) }
        case .asleep:
            body(&ctx, eyes: .sleep, mouth: .o, arms: [(32, 146, -9), (168, 146, 9)],
                 back: { $0.fill(SVGPath.parse("M8 168Q8 150 30 150H170Q192 150 192 168Q192 186 170 186H30Q8 186 8 168Z"), with: .color(Color(hex: 0xbfcaff))) },
                 hat: { nightcap(&$0) }) { zzz(&$0, t) }
        case .cheer:
            body(&ctx, eyes: .happy, mouth: .open, arms: [(34, 100 - 4 * w, 140), (166, 100 - 4 * w, -140)], back: { confetti(&$0, t) }, held: 32) { medal(&$0, w) }
        case .searching:
            body(&ctx, eyes: open(-5, 2 * w), mouth: .o, arms: [(170, 137, 9)]) { var m = $0; m.translateBy(x: 6 * w, y: 0); magnifier(&m); question(&$0, w) }
        case .play:
            body(&ctx, eyes: open(4 * cos(2 * .pi * t), -7), mouth: .open, arms: [(36, 104 + 6 * w, 130), (164, 104 - 6 * w, -130)]) { juggle($0, t) }
        case .saved:
            body(&ctx, eyes: .happy, mouth: .smile, arms: [], held: 32) { hug(&$0, t, w) }
        case .stats:
            body(&ctx, eyes: open(0, 6), mouth: .smile, arms: [], held: 32) { chart(&$0, t) }
        case .settings:
            body(&ctx, eyes: open(5, -6), mouth: .smile, arms: [Self.rest, (164, 106, -140)], back: { gears($0, t) }) { _ in }
        case .ai:
            body(&ctx, eyes: open(5, -5), mouth: .open, arms: [Self.rest]) { wand(&$0, t, w) }
        case .clock:
            body(&ctx, eyes: open(0, 6), mouth: .o, arms: [], held: 32) { alarm(&$0, t, w) }
        case .graduate:
            body(&ctx, eyes: .happy, mouth: .open, arms: [Self.rest], hat: { mortarboard($0, w) }) { diploma(&$0, w) }
        case .tones:
            body(&ctx, eyes: .happy, mouth: .open, arms: [Self.rest, (170, 116, -120)]) { tones($0, t) }
        case .goal:
            body(&ctx, eyes: t < 0.2 ? open(6, -5) : .happy, mouth: .open, arms: []) { bell(&$0, w); target(&$0, t) }
        case .cards:
            body(&ctx, eyes: open(6, -5), mouth: .smile, arms: [Self.rest]) { returning(&$0, t) }
        case .paint:
            body(&ctx, eyes: open(5, -5 + 2 * w), mouth: .smile, arms: [], back: { rainbow($0, t) }, hat: { beret($0) }) { palette(&$0); paintbrush(&$0, w) }
        case .headphones:
            body(&ctx, eyes: .happy, mouth: .open, arms: [Self.rest, (170, 137, 9)], hat: { headphones($0) }) { notes($0, t) }
        case .robot:
            body(&ctx, eyes: open(6, 1), mouth: .open, arms: [Self.rest]) { robot($0, t, w); arm(&$0, 152, 150, -50) }
        case .key:
            body(&ctx, eyes: open(5, -5), mouth: .open, arms: [Self.rest]) { key(&$0, t, w) }
        case .sync:
            body(&ctx, eyes: open(5, -3), mouth: .smile, arms: [Self.rest]) { cloud(&$0, t) }
        case .backup:
            body(&ctx, eyes: open(6, 5 * t), mouth: .smile, arms: [Self.rest]) { chest(&$0, t) }
        }
    }

    // MARK: Body

    private func body(_ ctx: inout GraphicsContext, eyes: Eyes, mouth m: Mouth, arms: [(CGFloat, CGFloat, Double)],
                             back: (inout GraphicsContext) -> Void = { _ in }, hat: (inout GraphicsContext) -> Void = { _ in },
                             held: CGFloat = 13, front: (inout GraphicsContext) -> Void) {
        guard let look = mascot.flat else {
            // A pixel mascot stands taller, with its feet on the ground and its hands higher: what it wears comes down, what it holds goes up, by `held`.
            func hangs(_ left: Bool) -> Bool { arms.contains { ($0.0 < 100) == left && $0.1 > 130 } }
            switch part {
            case .back: back(&ctx)
            case .mascot, .whole:
                let e: PixelMascot.Eyes = switch eyes {
                case .open(let dx, let dy): .open(dx: dx * 0.6, dy: dy * 0.6)
                case .wink: .wink
                case .happy: blink ? .closed : .happy
                case .sleep: .closed
                }
                PixelMascot.draw(ctx, look: mascot, eyes: e, w: w, arms: (hangs(true), hangs(false)))
            case .front:
                ctx.translateBy(x: 0, y: -PixelMascot.lift(w))
                var worn = ctx
                worn.translateBy(x: 0, y: 8)
                hat(&worn)
                space.transform = ctx.transform
                for (x, y, _) in arms where y <= 130 { reach(ctx, x + (x < 100 ? -8 : 8), y - 14) }
                ctx.translateBy(x: 0, y: -held)
                front(&ctx)
            }
            return
        }
        back(&ctx)
        let moment = FlatLook.Moment(sway: w, drop: 3)
        if let own = look.own {
            ctx.fill(ellipse(100, 171, 46, 6), with: .color(.black.opacity(0.12)))
            let e: FlatLook.Face.Eyes = switch eyes {
            case .open(let dx, let dy): .open(dx: dx, dy: dy)
            case .wink: .wink
            case .happy: blink ? .shut : .happy
            case .sleep: .shut
            }
            // What it wears presses down what is on its head.
            var worn = moment
            if [.asleep, .graduate, .paint, .headphones].contains(pose) { worn.top = 0.1 }
            own.body(ctx, worn, .init(eyes: e, mouth: m == .open ? .open : m == .o ? .o : .smile))
            // Hats and headphones are cut for Baobao's wider head.
            var narrow = ctx.about(100, 0, sx: 0.87)
            hat(&narrow)
            space.transform = ctx.transform
            // An arm that only hangs does so its own way.
            for (x, y, r) in arms { let rest = own.hand(x < 100, 0); y > 130 ? arm(&ctx, rest.x, rest.y, 0) : arm(&ctx, x, y, r) }
            front(&ctx)
            return
        }
        ctx.fill(ellipse(100, 168, 58, 8), with: .color(.black.opacity(0.12)))
        // The dough in its shade, then the lit dough shifted up-left: the shade is the crescent left on the right and bottom.
        ctx.fill(Self.bun, with: .color(Color(hex: look.shade)))
        var lit = ctx
        lit.clip(to: Self.bun)
        lit.translateBy(x: -12, y: -9)
        lit.fill(Self.bun, with: .color(Color(hex: look.fur)))
        look.over(ctx, moment)
        hat(&ctx)
        drawEyes(&ctx, eyes)
        for cx in [60.0, 140.0] { ctx.fill(ellipse(cx, 130, 11, 7), with: .color(Color(hex: look.cheek))) }
        drawMouth(&ctx, m)
        for (x, y, r) in arms { arm(&ctx, x, y, r) }
        front(&ctx)
    }

    /// The left arm hanging at his side, where `MascotMark` has it.
    private static let rest: (CGFloat, CGFloat, Double) = (30, 137, -9)

    private func arm(_ ctx: inout GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ deg: Double) {
        guard let look = mascot.flat else { return reach(ctx, x, y) }
        if let own = look.own {
            // As a pixel mascot's: from its shoulder, however the prop it holds is turned.
            var c = ctx
            c.transform = space.transform
            return own.arm(c, .init(), CGPoint(x: x, y: y).applying(ctx.transform).applying(space.transform.inverted()))
        }
        var a = ctx
        a.translateBy(x: x, y: y)
        a.rotate(by: .degrees(deg))
        a.fill(ellipse(0, 0, 12, 15), with: .color(Color(hex: look.arm)))
    }

    /// A pixel mascot's arm, from its shoulder to a hand at (x, y) in `ctx`, however that is turned.
    private func reach(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat) {
        let hand = CGPoint(x: x, y: y).applying(ctx.transform).applying(space.transform.inverted())
        var c = ctx
        c.transform = space.transform
        PixelMascot.arm(c, mascot, from: CGPoint(x: hand.x < 100 ? 38 : 162, y: 110), to: hand)
    }

    /// Big whites, dark pupils and a catchlight, the pupils turned by (dx, dy).
    private func drawEyes(_ ctx: inout GraphicsContext, _ eyes: Eyes) {
        let round = StrokeStyle(lineWidth: 6, lineCap: .round)
        switch eyes {
        case .happy: ctx.stroke(SVGPath.parse("M66 116Q78 100 90 116M110 116Q122 100 134 116"), with: .color(Self.ink), style: round)
        case .sleep: ctx.stroke(SVGPath.parse("M66 112Q78 124 90 112M110 112Q122 124 134 112"), with: .color(Self.ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
        case .open(let dx, let dy):
            for cx in [78.0, 122.0] { eye(&ctx, cx, dx, dy) }
        case .wink:
            eye(&ctx, 78, 0, 0)
            ctx.stroke(SVGPath.parse("M110 114Q122 100 134 114"), with: .color(Self.ink), style: round)
        }
    }

    private func eye(_ ctx: inout GraphicsContext, _ cx: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
        ctx.fill(ellipse(cx, 108, 17, 20), with: .color(.white))
        ctx.fill(ellipse(cx + dx, 111 + dy, 10, 12), with: .color(Self.ink))
        ctx.fill(circle(cx + dx + 4, 105 + dy, 4.2), with: .color(.white))
    }

    private func drawMouth(_ ctx: inout GraphicsContext, _ m: Mouth) {
        switch m {
        case .o: ctx.fill(ellipse(100, 138, 5, 6), with: .color(Self.mouthFill))
        case .smile: ctx.stroke(SVGPath.parse("M90 134Q100 143 110 134"), with: .color(Self.ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
        case .open:
            ctx.fill(Self.mouth, with: .color(Self.mouthFill))
            var t = ctx
            t.clip(to: Self.mouth)
            t.fill(ellipse(100, 152, 11, 9), with: .color(Self.tongue))
        }
    }

    // MARK: Props

    private func book(_ ctx: inout GraphicsContext) {
        var b = ctx
        b.translateBy(x: 100, y: 152)
        b.fill(SVGPath.parse("M-50 -16L0 -8L50 -16L50 22L0 30L-50 22Z"), with: .color(Color(hex: 0xd93a46)))
        b.fill(SVGPath.parse("M-46 -20Q-22 -24 -2 -12L-2 22Q-22 12 -46 16Z"), with: .color(.white))
        b.fill(SVGPath.parse("M46 -20Q22 -24 2 -12L2 22Q22 12 46 16Z"), with: .color(Color(hex: 0xf1f3f9)))
        b.stroke(SVGPath.parse("M-38 -10Q-22 -12 -10 -5M-38 -1Q-22 -3 -10 4M-38 8Q-24 6 -14 12M38 -10Q22 -12 10 -5M38 -1Q22 -3 10 4"),
                 with: .color(Color(hex: 0xc5cbe0)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        b.fill(SVGPath.parse("M22 -16V2L28 -3L34 2V-17Z"), with: .color(Color(hex: 0xffc83d)))
    }

    private func lantern(_ ctx: inout GraphicsContext) {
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

    private func fan(_ ctx: inout GraphicsContext) {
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

    private func hello(_ ctx: inout GraphicsContext) {
        if pixel {
            // Wide enough for 你好 at eleven pixels tall.
            for (x, y, w, h, hex) in [(95, 5, 135, 65, 0xd9dee6), (100, 0, 125, 75, 0xd9dee6), (100, 5, 125, 65, 0xffffff), (110, 70, 10, 10, 0xffffff)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] {
                ctx.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(Color(hex: hex)))
            }
            return say(ctx, "你好", .body, 0x5b3a29, at: CGPoint(x: 162.5, y: 37.5))
        }
        var b = ctx
        b.translateBy(x: 108, y: 14)
        b.scaleBy(x: 0.92, y: 0.92)
        let bubble = SVGPath.parse("M8 0H72Q84 0 84 12V40Q84 52 72 52H34L20 64L22 52H8Q-4 52 -4 40V12Q-4 0 8 0Z")
        b.stroke(bubble, with: .color(Color(hex: 0x5b3a29).opacity(0.18)), lineWidth: 6)
        b.fill(bubble, with: .color(.white))
        b.draw(Text("你好").font(.custom("LXGW WenKai GB", size: 26)).foregroundColor(Color(hex: 0x5b3a29)), at: CGPoint(x: 40, y: 26))
        ctx.stroke(SVGPath.parse("M178 80L188 74M180 94L192 94M176 108L186 114"), with: .color(.white), style: StrokeStyle(lineWidth: 5, lineCap: .round))
    }

    private func steam(_ ctx: inout GraphicsContext) {
        var s = ctx
        s.translateBy(x: 0, y: 14)
        s.stroke(SVGPath.parse("M74 40Q66 28 74 16Q82 4 74 -8M100 34Q92 22 100 10Q108 -2 100 -14M126 40Q118 28 126 16Q134 4 126 -8"),
                 with: .color(.white.opacity(0.55)), style: StrokeStyle(lineWidth: 7, lineCap: .round))
        ctx.fill(Path(CGRect(x: 24, y: 132, width: 152, height: 8)), with: .color(Color(hex: 0xc98a3e)))
    }

    private func steamer(_ ctx: inout GraphicsContext) {
        let band = Color(hex: 0xd99446)
        ctx.fill(SVGPath.parse("M18 138H182V182Q182 196 166 196H34Q18 196 18 182Z"), with: .color(Color(hex: 0xe9ad5c)))
        ctx.fill(Path(roundedRect: CGRect(x: 14, y: 128, width: 172, height: 20), cornerRadius: 10), with: .color(Color(hex: 0xf6c272)))
        ctx.fill(Path(CGRect(x: 18, y: 160, width: 164, height: 7)), with: .color(band))
        ctx.fill(Path(CGRect(x: 18, y: 178, width: 164, height: 6)), with: .color(band))
        ctx.fill(Path(roundedRect: CGRect(x: 86, y: 168, width: 28, height: 8), cornerRadius: 4), with: .color(Color(hex: 0xc27f35)))
    }

    private func stroke(_ ctx: inout GraphicsContext) {
        ctx.stroke(SVGPath.parse("M24 186Q60 168 92 180Q124 192 150 174"), with: .color(Color(hex: 0x2b2321).opacity(0.85)), style: StrokeStyle(lineWidth: 9, lineCap: .round))
    }

    private func brush(_ ctx: inout GraphicsContext) {
        var b = ctx
        b.translateBy(x: 160, y: 150)
        b.rotate(by: .degrees(30))
        b.fill(Path(roundedRect: CGRect(x: -6, y: -70, width: 12, height: 62), cornerRadius: 6), with: .color(Color(hex: 0x9a4f2c)))
        b.fill(Path(roundedRect: CGRect(x: -7, y: -14, width: 14, height: 10), cornerRadius: 3), with: .color(Color(hex: 0xffc83d)))
        b.fill(SVGPath.parse("M-7 -4Q-9 14 0 26Q9 14 7 -4Z"), with: .color(Color(hex: 0x2b2321)))
        b.stroke(circle(0, -74, 5), with: .color(Color(hex: 0xc4423b)), lineWidth: 3)
    }

    private func nightcap(_ ctx: inout GraphicsContext) {
        ctx.fill(SVGPath.parse("M74 62Q88 18 140 20Q160 22 170 40Q150 34 136 40Q122 46 128 64Z"), with: .color(Color(hex: 0x4f64e8)))
        ctx.fill(SVGPath.parse("M70 62Q100 52 132 64L130 74Q100 64 72 72Z"), with: .color(.white))
        ctx.fill(circle(172, 42, 10), with: .color(.white))
    }

    /// Each z drifts up and fades in turn.
    private func zzz(_ ctx: inout GraphicsContext, _ t: Double) {
        for (i, (s, x, y, size)) in [("z", 152.0, 88.0, 22.0), ("z", 168, 66, 28), ("Z", 188, 40, 34)].enumerated() {
            let w = sin(2 * .pi * (t - Double(i) * 0.18))
            var z = ctx
            z.opacity = 0.75 + 0.25 * w
            say(z, s, .display(size, .black), 0x9db0ff, at: CGPoint(x: x, y: y - 5 * w), corner: true)
        }
    }

    private func medal(_ ctx: inout GraphicsContext, _ w: Double) {
        // Hung below his smile.
        let m = ctx.about(100, 156, turn: 4 * w)
        m.shape("M88 168L82 200L93 194L100 204L107 194L118 200L112 168Z", 0xef4136)
        m.dot(100, 175, 17, 0xd98a00); m.dot(100, 172.5, 17, 0xffc83d)
        m.fill(Icon.starPath(100, 172.5, 10.5), with: .color(Color(hex: 0xfff3c4)))
    }

    private func confetti(_ ctx: inout GraphicsContext, _ t: Double) {
        let bits: [(CGFloat, CGFloat, UInt32)] = [(8, 40, 0xff5a52), (40, 12, 0x1fa8f0), (160, 10, 0x9c6bff), (194, 44, 0x46b81f), (-12, 84, 0xffc83d), (212, 88, 0xff63b4)]
        for (i, (x, y, hex)) in bits.enumerated() {
            let w = sin(2 * .pi * (t + Double(i) / 6))
            let c = ctx.about(x, y, turn: Double(i) * 50 + 25 * w)
            c.box(x - 8, y - 4 + 6 * w, 16, 8, 2.5, hex)
        }
    }

    private func magnifier(_ ctx: inout GraphicsContext) {
        ctx.line("M48 136L34 166", 0x5b2fc4, 11)
        ctx.stroke(circle(62, 108, 30), with: .color(Color(hex: 0x9c6bff)), lineWidth: 9)
        ctx.fill(circle(62, 108, 26), with: .color(.white.opacity(0.25)))
        ctx.line("M46 100Q50 90 60 88", 0xffffff, 5)
        arm(&ctx, 38, 158, 30)
    }

    private func question(_ ctx: inout GraphicsContext, _ w: Double) {
        let q = ctx.about(176, 50, turn: 10 * w)
        q.line("M160 34Q162 16 178 18Q196 22 190 38Q186 46 176 50V58", 0x9c6bff, 11); q.dot(176, 76, 6.5, 0x9c6bff)
    }

    /// Practice: three word tiles juggled round over his head.
    private func juggle(_ ctx: GraphicsContext, _ t: Double) {
        let tiles: [(String, UInt32, UInt32)] = [("字", 0x58cc02, 0x58a700), ("词", 0x1cb0f6, 0x1899d6), ("玩", 0xff9600, 0xcd7900)]
        for (i, (s, face, edge)) in tiles.enumerated() {
            let a = 2 * .pi * (t + Double(i) / 3)
            let x = 100 + 80 * cos(a), y = pixel ? 40 + 18 * sin(a) : 22 + 26 * sin(a)
            let tile = ctx.about(x, y, turn: pixel ? 0 : 14 * sin(a)), r: CGFloat = pixel ? 20 : 17
            tile.box(x - r, y - r + 4, r * 2, r * 2, 9, edge)
            tile.box(x - r, y - r, r * 2, r * 2, 9, face)
            say(tile, pixel ? ["大", "人", "中"][i] : s, .custom("LXGW WenKai GB", size: 22), 0xffffff, at: CGPoint(x: x, y: y))
        }
    }

    /// Saved: a big gold star hugged in both arms, beating, with sparkles twinkling.
    private func hug(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        let r = 35 * (1 + 0.03 * w)
        ctx.fill(Icon.starPath(100, 178, r), with: .color(Color(hex: 0xe0a100)))
        ctx.fill(Icon.starPath(100, 174.5, r), with: .color(Color(hex: 0xffc83d)))
        ctx.fill(Icon.starPath(94, 170, r * 0.32), with: .color(Color(hex: 0xfff3c4)))
        arm(&ctx, 65, 183, 40); arm(&ctx, 135, 183, -40)
        sparkle(ctx, 196, 104, 11 * twinkle(t, 0), 0xffc83d)
        sparkle(ctx, 112, 96, 8 * twinkle(t, 0.5), 0xff63b4)
    }

    /// Stats: a card of three bars growing and shrinking in turn, which he holds up.
    private func chart(_ ctx: inout GraphicsContext, _ t: Double) {
        // Held before him in both hands, below his mouth; the grey edge keeps the white card off white pages.
        ctx.box(55, 147, 90, 60, 13, 0xd9dee6)
        ctx.box(57.5, 149.5, 85, 52, 11, 0xffffff)
        let bars: [(CGFloat, UInt32, UInt32)] = [(20, 0x58cc02, 0x58a700), (31, 0x1cb0f6, 0x1899d6), (41, 0xff9600, 0xcd7900)]
        for (i, (base, face, edge)) in bars.enumerated() {
            let h = base * (0.75 + 0.25 * sin(2 * .pi * (t - Double(i) * 0.2)))
            let x = 73 + CGFloat(i) * 20
            ctx.box(x, 196 - h, 14, h, 4, edge)
            ctx.box(x, 196 - h, 14, h - 3, 4, face)
        }
        arm(&ctx, 55, 176, 12); arm(&ctx, 145, 176, -12)
    }

    /// Settings: two gears turning behind him, one he reaches up to.
    private func gears(_ ctx: GraphicsContext, _ t: Double) {
        gear(ctx, 178, 70, 28, teeth: 8, turn: 45 * t, 0x8a9bb0, 0x6b7c91)
        gear(ctx, 134, 24, 17, teeth: 6, turn: -60 * t, 0xffc83d, 0xe0a100)
    }

    private func gear(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, teeth: Int, turn: Double, _ face: UInt32, _ edge: UInt32) {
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
    private func wand(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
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
    private func alarm(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        // Held before him in both hands, below his mouth.
        let whole = ctx
        var ctx = ctx
        ctx.translateBy(x: 100, y: 173); ctx.scaleBy(x: 0.72, y: 0.72); ctx.translateBy(x: -154, y: -150)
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
        var hands = whole
        arm(&hands, 71, 172, 16); arm(&hands, 129, 172, -16)
    }

    /// Pronunciation: the four tones floating up from his song, each in its tone colour.
    private func tones(_ ctx: GraphicsContext, _ t: Double) {
        let marks: [(String, CGFloat, CGFloat, UInt32)] = [("ā", 150, 92, 0x1cb0f6), ("á", 170, 66, 0x58cc02), ("ǎ", 190, 40, 0xff9600), ("à", 208, 14, 0xff4b4b)]
        for (i, (s, x, y, hex)) in marks.enumerated() {
            let w = sin(2 * .pi * (t - Double(i) * 0.15))
            var m = ctx
            m.opacity = 0.7 + 0.3 * w
            // The pixel letters are taller, and stand in two rows.
            let p = pixel ? CGPoint(x: 128 + CGFloat(i) * 27, y: i % 2 == 0 ? 42 : 76) : CGPoint(x: x, y: y)
            say(m, s, .display(30, .black), hex, at: CGPoint(x: p.x, y: p.y - 6 * w), corner: true)
        }
    }

    /// Lessons: a graduation cap, its tassel swinging.
    private func mortarboard(_ ctx: GraphicsContext, _ w: Double) {
        ctx.shape("M72 60Q100 46 128 60V72Q100 62 72 72Z", 0x26323a)
        ctx.shape("M100 33L156 49L100 65L44 49Z", 0x26323a)
        ctx.shape("M100 30L156 46L100 62L44 46Z", 0x37464f)
        ctx.line("M100 46L148 50L\(148 + 4 * w) 78", 0xffc83d, 3.5)
        ctx.dot(148 + 4 * w, 80, 5, 0xffc83d)
        ctx.dot(100, 46, 4.5, 0xffc83d)
    }

    /// Lessons: a rolled diploma held up, tied in red.
    private func diploma(_ ctx: inout GraphicsContext, _ w: Double) {
        let d = ctx.about(160, 122, turn: -35 + 8 * w)
        d.box(130, 116, 60, 20, 10, 0xe3d3b0)
        d.box(130, 112, 60, 20, 10, 0xfff8ea)
        d.box(156, 110, 9, 24, 2, 0xef4136)
        arm(&ctx, 162, 132, -30)
    }

    // MARK: Props of the Settings pages

    /// Goal & Reminders: a bell he rings.
    private func bell(_ ctx: inout GraphicsContext, _ w: Double) {
        var b = ctx.about(28, 104, turn: 16 * w)
        b.line("M28 104V84", 0x8a4b2a, 8)
        b.dot(28 - 5 * w, 48, 6, 0xe0a100)
        b.shape("M8 54Q12 50 14 74Q16 88 28 88Q40 88 42 74Q44 50 48 54Q50 47 28 47Q6 47 8 54Z", 0xe0a100)
        b.shape("M8 52Q12 48 14 70Q16 84 28 84Q40 84 42 70Q44 48 48 52Q50 45 28 45Q6 45 8 52Z", 0xffc83d)
        b.line("M20 60V72", 0xfff3c4, 4)
        arm(&b, 30, 108, 150)
        var ring = ctx
        ring.opacity = abs(w)
        ring.line("M-6 40L-14 32M-10 58H-20", 0xffc83d, 5)
    }

    /// Goal & Reminders: a target he holds up, hit in the middle each time round.
    private func target(_ ctx: inout GraphicsContext, _ t: Double) {
        let hit = 0.2, k = min(1, t / hit), shake = t < hit ? 0 : 5 * exp(-(t - hit) * 9) * sin((t - hit) * 60)
        let c = ctx.about(162, 150, turn: shake)
        c.line("M164 158L176 128", 0x8a4b2a, 8)
        c.dot(184, 100, 36, 0xc42a2a); c.dot(184, 96, 36, 0xef4136); c.dot(184, 96, 26, 0xffffff); c.dot(184, 96, 16.5, 0xef4136); c.dot(184, 96, 7, 0xffc83d)
        // It comes from up right, and is gone before the next.
        var a = c
        a.opacity = min(1, (1 - t) / 0.08)
        a.translateBy(x: 60 * (1 - k), y: -60 * (1 - k))
        a.line("M185 95L212 68", 0x3a2418, 5)
        a.line("M206 74L208 60M206 74L220 72M212 68L215 54M212 68L226 65", 0x1cb0f6, 5)
        arm(&ctx, 162, 154, -20)
    }

    /// Spaced Repetition: a card that turns over and over, coming back round.
    private func returning(_ ctx: inout GraphicsContext, _ t: Double) {
        let x: CGFloat = 184, y: CGFloat = 78, turn = cos(2 * .pi * t)
        for i in 0..<2 {
            let c = ctx.about(x, y, turn: 180 * t + Double(i) * 180)
            c.line("M\(x - 38) \(y + 10)Q\(x - 40) \(y - 26) \(x - 8) \(y - 38)", 0x46b81f, 7)
            c.shape("M\(x - 14) \(y - 50)L\(x + 6) \(y - 40)L\(x - 12) \(y - 26)Z", 0x46b81f)
        }
        // Never quite edge on, or it blinks out.
        let c = ctx.about(x, y, sx: turn < 0 ? min(-0.15, turn) : max(0.15, turn))
        c.box(x - 19, y - 21, 38, 48, 7, turn > 0 ? 0xc42a2a : 0x1899d6)
        c.box(x - 19, y - 25, 38, 48, 7, turn > 0 ? 0xffffff : 0x1cb0f6)
        if turn > 0 {
            c.box(x - 19, y - 25, 38, 9, 4, 0xef4136)
            if !pixel || turn > 0.7 { say(c, pixel ? "大" : "学", .custom("LXGW WenKai GB", size: 28), 0x3a2418, at: CGPoint(x: x, y: y + 4)) }
        } else {
            c.line("M\(x - 9) \(y - 1)L\(x - 2) \(y + 7)L\(x + 10) \(y - 9)", 0xffffff, 7)
        }
        arm(&ctx, 158, 122, -145)
    }

    /// Appearance: the colours he has just painted, a new one with each stroke.
    private func rainbow(_ ctx: GraphicsContext, _ t: Double) {
        for (i, hex) in [UInt32(0xff5a52), 0xffc83d, 0x46b81f, 0x1cb0f6].enumerated() {
            let r = 74 - CGFloat(i) * 13, k = min(1, max(0, t * 5 - Double(i) * 0.75)), fade = min(1, (1 - t) / 0.12)
            guard k > 0 else { continue }
            var c = ctx
            c.opacity = fade
            c.stroke(Path { $0.addArc(center: CGPoint(x: 152, y: 66), radius: r, startAngle: .degrees(205), endAngle: .degrees(205 + 150 * k), clockwise: false) }, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: 11, lineCap: .round))
        }
    }
    private func beret(_ ctx: GraphicsContext) {
        let c = ctx.about(100, 60, turn: -10)
        c.line("M98 34L102 22", 0xa82a24, 6)
        c.shape("M52 56Q46 28 98 28Q152 28 150 52Q148 66 122 66H72Q54 66 52 56Z", 0xd8433a)
        c.shape("M66 60H134V70Q100 62 66 70Z", 0xa82a24)
        c.line("M70 44Q80 36 94 36", 0xf07a6a, 5)
    }
    private func palette(_ ctx: inout GraphicsContext) {
        ctx.shape("M52 142Q88 142 86 170Q84 196 48 198Q8 198 8 170Q8 142 52 142Z", 0xc98a3e)
        ctx.shape("M52 138Q88 138 86 166Q84 192 48 194Q8 194 8 166Q8 138 52 138Z", 0xf0c27a)
        ctx.dot(28, 156, 7.5, 0xef4136); ctx.dot(48, 149, 7.5, 0xffc83d); ctx.dot(68, 158, 7.5, 0x46b81f); ctx.dot(24, 176, 7.5, 0x1cb0f6)
        // A pixel arm would run right across the paints.
        if pixel { arm(&ctx, 26, 140, 0) } else { arm(&ctx, 58, 180, 60) }
    }
    private func paintbrush(_ ctx: inout GraphicsContext, _ w: Double) {
        var b = ctx.about(160, 146, turn: 24 + 12 * w)
        b.box(155, 86, 10, 74, 5, 0x9a4f2c)
        b.box(153, 82, 14, 16, 3, 0xc5cbe0)
        b.shape("M152 84Q148 66 160 54Q172 66 168 84Z", 0x1cb0f6)
        arm(&b, 160, 142, -20)
    }

    /// Sound & Voice: headphones, and the music in them.
    private func headphones(_ ctx: GraphicsContext) {
        ctx.line("M34 108Q30 38 100 38Q170 38 166 108", 0x37464f, 11)
        ctx.line("M50 74Q62 46 94 43", 0x6f8290, 4)
        for (x, inner) in [(CGFloat(18), CGFloat(34)), (158, 158)] {
            ctx.box(inner, 90, 8, 44, 4, 0x26323a)
            ctx.box(x, 90, 24, 48, 11, 0xd6336c); ctx.box(x, 86, 24, 48, 11, 0xff5c93)
        }
    }
    private func notes(_ ctx: GraphicsContext, _ t: Double) {
        for (i, (x, y, hex)) in [(188.0, 66.0, 0x1cb0f6), (4, 60, 0xff9600), (206, 26, 0xa560f8)].enumerated() as EnumeratedSequence<[(Double, Double, UInt32)]> {
            let w = sin(2 * .pi * (t - Double(i) * 0.3)), n = ctx.about(x, y, turn: 10 * w)
            n.line("M\(x + 6) \(y - 4 * w)V\(y - 26 - 4 * w)Q\(x + 10) \(y - 16 - 4 * w) \(x + 18) \(y - 14 - 4 * w)", hex, 5.5)
            n.oval(x, y + 1 - 4 * w, 8.5, 7, hex)
        }
    }

    /// Settings › AI: a small robot at his side, thinking, its light going on and off.
    private func robot(_ ctx: GraphicsContext, _ t: Double, _ w: Double) {
        let c = ctx.about(192, 188, turn: 3 * w)
        c.line("M192 92V74", 0x8a9bb0, 6)
        c.fill(circle(192, 68, 13), with: .color(Color(hex: 0xffd24a).opacity(0.4 * max(0, w))))
        c.dot(192, 68, 8, w > 0 ? 0xffc83d : 0xe0a100)
        c.box(176, 146, 32, 38, 8, 0x8a9bb0); c.box(176, 142, 32, 38, 8, 0xc9d6e4)
        c.box(182, 184, 8, 10, 3, 0x6b7c91); c.box(194, 184, 8, 10, 3, 0x6b7c91)
        c.line("M210 152L\(222) \(150 - 12 * w)", 0x8a9bb0, 8)
        c.box(158, 92, 68, 54, 14, 0x8a9bb0); c.box(158, 88, 68, 54, 14, 0xdfe8f2)
        c.box(166, 97, 52, 36, 9, 0x24405a)
        if t > 0.9 { c.line("M176 114H184M200 114H208", 0x5fe0ff, 5) } else { c.dot(180, 112, 5.5, 0x5fe0ff); c.dot(204, 112, 5.5, 0x5fe0ff) }
        c.line("M187 122Q192 127 197 122", 0x5fe0ff, 4)
        c.dot(192, 160, 5, 0xff5c93)
    }

    /// AI › Gemini: the key to it.
    private func key(_ ctx: inout GraphicsContext, _ t: Double, _ w: Double) {
        for (i, (x, y, r, hex)) in [(142.0, 34.0, 11.0, 0x1cb0f6), (226, 92, 10, 0xa560f8), (226, 22, 9, 0xff63b4)].enumerated() as EnumeratedSequence<[(CGFloat, CGFloat, CGFloat, UInt32)]> { sparkle(ctx, x, y, r * twinkle(t, Double(i) / 3), hex) }
        var k = ctx.about(162, 150, turn: 14 + 8 * w)
        for (d, hex) in [(CGFloat(4), UInt32(0xd98a00)), (0, 0xffc83d)] {
            k.line("M168 \(88 + d)V\(168 + d)", hex, 12)
            k.line("M172 \(148 + d)H186M172 \(164 + d)H182", hex, 10)
            k.stroke(circle(168, 62 + d, 21), with: .color(Color(hex: hex)), lineWidth: 14)
        }
        k.line("M152 56Q155 47 163 44", 0xfff3c4, 5)
        arm(&k, 164, 126, -20)
    }

    /// Sync: his phone, and what goes up to the cloud and comes down from it.
    private func cloud(_ ctx: inout GraphicsContext, _ t: Double) {
        for (d, hex) in [(CGFloat(5), UInt32(0x6db8ef)), (0, 0xb8e2ff)] {
            ctx.dot(158, 34 + d, 17, hex); ctx.dot(186, 22 + d, 24, hex); ctx.dot(210, 36 + d, 15, hex); ctx.box(148, 32 + d, 72, 19, 9, hex)
        }
        ctx.oval(178, 14, 8, 5, 0xffffff)
        for (x, up, hex) in [(CGFloat(173), true, UInt32(0x46b81f)), (199, false, 0xff9600)] {
            // Each goes across the gap, fading in and out at its ends.
            let k = (t + (up ? 0 : 0.5)).truncatingRemainder(dividingBy: 1), y = up ? 98 - 24 * k : 74 + 24 * k, s: CGFloat = up ? 1 : -1
            var a = ctx
            a.opacity = min(1, min(k, 1 - k) * 5)
            a.line("M\(x) \(y + 9 * s)V\(y - 6 * s)", hex, 7)
            a.shape("M\(x - 11) \(y - 3 * s)H\(x + 11)L\(x) \(y - 15 * s)Z", hex)
        }
        let p = ctx.about(184, 150, turn: 6)
        p.box(164, 116, 42, 70, 9, 0x26323a); p.box(168, 122, 34, 56, 5, 0x1cb0f6)
        p.box(173, 128, 24, 7, 3, 0xffffff); p.box(173, 139, 16, 7, 3, 0xbfe6fb); p.box(173, 160, 24, 12, 4, 0x58cc02)
        arm(&ctx, 163, 158, -30)
    }

    /// Backup & Data: words dropping into a chest, to be kept.
    private func chest(_ ctx: inout GraphicsContext, _ t: Double) {
        // The lid, open behind, and the dark inside.
        ctx.box(130, 108, 90, 26, 12, 0x8a4b2a); ctx.box(135, 113, 80, 20, 8, 0x5b3020)
        ctx.box(134, 130, 82, 24, 2, 0x3a2418)
        for i in 0..<2 {
            let k = (t + Double(i) / 2).truncatingRemainder(dividingBy: 1), y = 22 + 122 * k * k, x: CGFloat = i == 0 ? 160 : 190
            var c = ctx
            c.opacity = min(1, k * 6)
            c.clip(to: Path(CGRect(x: 100, y: -60, width: 140, height: 212)))
            let card = c.about(x, y, turn: pixel ? 0 : (i == 0 ? -14 : 12) * (1 - k))
            card.box(x - 16, y - 14, 32, 34, 7, i == 0 ? 0x58a700 : 0x1899d6); card.box(x - 16, y - 18, 32, 34, 7, i == 0 ? 0x58cc02 : 0x1cb0f6)
            say(card, pixel ? ["中", "大"][i] : ["字", "词"][i], .custom("LXGW WenKai GB", size: 21), 0xffffff, at: CGPoint(x: x, y: y - 1))
        }
        ctx.box(128, 146, 94, 50, 8, 0x8a4b2a); ctx.box(128, 146, 94, 45, 8, 0xb5652f)
        for x in [138, 204] as [CGFloat] { ctx.box(x, 146, 8, 45, 0, 0xffc83d) }
        ctx.box(128, 146, 94, 8, 3, 0xffc83d)
        ctx.box(166, 148, 18, 20, 4, 0xe0a100); ctx.box(166, 146, 18, 19, 4, 0xffe08a); ctx.dot(175, 156, 3.5, 0x5b3020)
        // A pixel arm would come out of the chest itself: it stays behind.
        if !pixel { arm(&ctx, 131, 162, 20) }
    }

    /// 0 to 1 and back once a loop, `phase` of a loop late.
    private func twinkle(_ t: Double, _ phase: Double) -> CGFloat { 0.5 + 0.5 * sin(2 * .pi * (t + phase)) }

    /// A four-pointed sparkle of radius `r`.
    private func sparkle(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32) {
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

    private func ellipse(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
    }
    private func circle(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path { ellipse(cx, cy, r, r) }
}
