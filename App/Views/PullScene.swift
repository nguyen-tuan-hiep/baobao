import SwiftUI

/// What the mascot does as a page is pulled down to sync: one act for each, a loop that the finger winds on and that
/// then plays while it syncs (see SyncRefresh). Drawn in a 300 by 108 box, the ground at 104.
enum PullScene {
    private static let ground: CGFloat = 104, k: CGFloat = 0.45

    @MainActor static var film: Film {
        let mascot = Mascot.current
        let seconds = switch mascot { case .baobao, .huhu: 1.1; case .miaomiao, .xiangxiang: 1.3; case .longlong, .jiujiu: 1.7; case .fengfeng, .gungun: 1.9 }
        return Film(key: "pull", size: CGSize(width: 190, height: 68.4), count: Int(seconds * 30), seconds: seconds, mascot: true) { t, _ in
            AnyView(Canvas { ctx, s in ctx.scaleBy(x: s.width / 300, y: s.width / 300); draw(ctx, mascot, t) })
        }
    }

    static func draw(_ ctx: GraphicsContext, _ mascot: Mascot, _ t: Double) {
        switch mascot {
        case .baobao: skip(ctx, t)
        case .huhu: chase(ctx, t)
        case .fengfeng: fly(ctx, t)
        case .miaomiao: toss(ctx, t)
        case .xiangxiang: water(ctx, t)
        case .gungun: roll(ctx, t)
        case .longlong: pearl(ctx, t)
        case .jiujiu: foxfire(ctx, t)
        }
    }

    // MARK: What they share

    /// `sin` of so many turns.
    private static func wave(_ turns: Double) -> Double { sin(2 * .pi * turns) }

    private static func shadow(_ ctx: GraphicsContext, _ x: CGFloat, up: CGFloat = 0) {
        let w = 27 * max(0.4, 1 - up / 50)
        ctx.fill(Path(ellipseIn: CGRect(x: x - w, y: ground - 2, width: w * 2, height: 5)), with: .color(.black.opacity(0.12)))
    }

    /// The mascot standing at `x`, or `up` in the air: leaning about its feet, turned about its middle, squashed to `sy`.
    private static func me(_ ctx: GraphicsContext, _ x: CGFloat, up: CGFloat = 0, lean: Double = 0, turn: Double = 0, sy: CGFloat = 1, look: CGPoint? = nil, shut: Bool = false,
                           arms: (l: Double, r: Double) = (0.2, 0.2), top: Double = 1, tails: Bool = true) {
        let flat = Pixels.flat, feet: CGFloat = flat ? 169 : 160
        var c = ctx
        c.translateBy(x: x, y: ground - up); c.scaleBy(x: k, y: k)
        c.rotate(by: .degrees(lean)); c.scaleBy(x: 2 - sy, y: sy)
        c.translateBy(x: -100, y: -feet)
        c = c.about(100, 112, turn: turn)
        // Its own shadow would go up with it.
        c.clip(to: Path(CGRect(x: -100, y: -100, width: 400, height: 100 + feet + 0.5)))
        if flat {
            MascotMark(mood: .happy, blink: shut, pose: MascotPose(armL: arms.l, armR: arms.r, top: top)).paint(c)
        } else {
            PixelMascot.draw(c, eyes: shut ? .closed : look.map { .open(dx: $0.x, dy: $0.y) } ?? .happy, tails: tails)
        }
    }

    /// Solid in the middle of the box, gone at its sides, for what streams past.
    private static func edge(_ x: CGFloat) -> Double { Double(max(0, min(1, min(x, 300 - x) / 45))) }

    /// Clouds going by to the left, `t` once round.
    private static func clouds(_ ctx: GraphicsContext, _ t: Double) {
        for (i, y) in [CGFloat(20), 78, 46].enumerated() {
            let x = 330 - CGFloat((t + Double(i) / 3).truncatingRemainder(dividingBy: 1)) * 360
            var c = ctx; c.opacity = edge(x) * 0.8
            Pixels.cells(c, Summer.cloud[...], x: x - 20, y: y, cell: 3, flat: Flat.cloud)
        }
    }

    // MARK: The acts

    /// Baobao skips rope: two turns a loop, off the ground as it passes under.
    private static func skip(_ ctx: GraphicsContext, _ t: Double) {
        let a = 4 * .pi * t, up = 15 * CGFloat(pow(max(0, -cos(a)), 0.7)), low = CGFloat(max(0, cos(a)))
        let hands = ground - up - 27, bend = -cos(a) * (cos(a) > 0 ? 88 : 42 + up)
        shadow(ctx, 150, up: up)
        func rope() {
            var p = Path()
            p.move(to: CGPoint(x: 114, y: hands))
            p.addCurve(to: CGPoint(x: 186, y: hands), control1: CGPoint(x: 78, y: hands + bend), control2: CGPoint(x: 222, y: hands + bend))
            ctx.stroke(p, with: .color(Color(hex: 0xe0483e)), style: StrokeStyle(lineWidth: 3.4, lineCap: .round))
        }
        // Down in front of him, up behind.
        if sin(a) < 0 { rope() }
        me(ctx, 150, up: up, sy: 1.04 - 0.13 * low, arms: (0.95 + 0.15 * sin(a), 0.95 + 0.15 * sin(a)), top: 1 + 0.12 * -cos(a))
        if sin(a) >= 0 { rope() }
        for x in [CGFloat(114), 186] { ctx.box(x - 3, hands - 5, 6, 11, 3, 0xffc83d) }
    }

    /// Huhu bounds after a silk ball over the grass.
    private static func chase(_ ctx: GraphicsContext, _ t: Double) {
        for i in 0..<6 {
            let x = 320 - CGFloat((t + Double(i) / 6).truncatingRemainder(dividingBy: 1)) * 340
            var c = ctx; c.opacity = edge(x)
            for (dx, h) in [(-5, 7), (0, 11), (5, 6)] as [(CGFloat, CGFloat)] { c.line("M\(x + dx * 0.4) \(ground + 2)L\(x + dx) \(ground + 2 - h * (i % 2 == 0 ? 1 : 0.7))", i % 2 == 0 ? 0x5aa84e : 0x7cc46a, 3) }
        }
        let bound = abs(wave(t)), up = 17 * CGFloat(bound), x = 122 + 10 * CGFloat(wave(t)), hop = 16 * CGFloat(abs(wave(t + 0.2)))
        shadow(ctx, x, up: up)
        me(ctx, x, up: up, lean: 9 - 7 * bound, sy: 0.9 + 0.14 * bound, arms: (0.3 + 1.5 * bound, 1.9 - 1.2 * bound), top: 0.95 + 0.1 * bound)
        ctx.fill(Path(ellipseIn: CGRect(x: 203, y: ground - 2, width: 24, height: 4)), with: .color(.black.opacity(0.12)))
        var b = ctx
        b.translateBy(x: 215, y: ground - 13 - hop); b.rotate(by: .degrees(360 * t))
        Flat.ball(b, 0, 0, 13, 0xe0483e, 0xb93029)
        b.clip(to: Path(ellipseIn: CGRect(x: -13, y: -13, width: 26, height: 26)))
        b.line("M-13 0H13M0 -13V13", 0xffc83d, 3); b.dot(0, 0, 5, 0xffe08a)
    }

    /// Fengfeng flies, wings beating, embers falling from its tail.
    private static func fly(_ ctx: GraphicsContext, _ t: Double) {
        clouds(ctx, t)
        let beat = wave(t * 4), up = 12 + 4 * CGFloat(wave(t)) - 3 * CGFloat(beat)
        for i in 0..<9 {
            let p = (t * 2 + Double(i) / 9).truncatingRemainder(dividingBy: 1), side = CGFloat((i * 5) % 9 - 4) / 4
            ctx.dot(150 + side * 16 - CGFloat(p) * 58, ground - up - 8 + CGFloat(p) * (10 + 8 * side), 4.4 * CGFloat(1 - p), [0xffd34d, 0xff8a2a, 0xf0432f][i % 3])
        }
        me(ctx, 150, up: up, lean: 6 + 5 * wave(t), arms: (1.4 + 0.85 * beat, 1.4 + 0.85 * beat), top: 1 + 0.1 * beat)
    }

    /// Miaomiao tosses two lucky coins, a paw to each, by turns.
    private static func toss(_ ctx: GraphicsContext, _ t: Double) {
        shadow(ctx, 150)
        /// How far up the paw is: it flicks as its coin comes down.
        func paw(_ p: Double) -> Double { 1.35 + 0.85 * pow(max(0, cos(2 * .pi * p)), 3) }
        let p = [t, (t + 0.5).truncatingRemainder(dividingBy: 1)]
        me(ctx, 150, lean: 6 * cos(2 * .pi * t) * -1, sy: 1 - 0.05 * abs(cos(2 * .pi * t)), arms: (paw(p[0]), paw(p[1])), top: 1 + 0.06 * wave(t * 2))
        for (i, side) in [CGFloat(-1), 1].enumerated() {
            let c = ctx.about(150 + side * 52, 50 - 36 * 4 * p[i] * (1 - p[i]), sx: max(0.14, abs(cos(4 * .pi * p[i])))), x = 150 + side * 52, y = 50 - 36 * 4 * p[i] * (1 - p[i])
            c.dot(x, y, 11.5, 0xd99a1e); c.dot(x, y, 9.5, 0xffc83d); c.box(x - 3.4, y - 3.4, 6.8, 6.8, 1, 0x9a6410)
        }
    }

    /// Xiangxiang waters a flower with its trunk.
    private static func water(_ ctx: GraphicsContext, _ t: Double) {
        let pump = wave(t * 2), sy = 1 + 0.045 * CGFloat(pump), x: CGFloat = 112, bloom = CGPoint(x: 214 + 4 * wave(t), y: 62)
        shadow(ctx, x)
        // The flower, nodding under the drops.
        Pixels.box(ctx, 194, ground - 3, 44, 5, 0x9a5a2a)
        for i in 0..<9 { let q = CGFloat(i) / 8; Pixels.box(ctx, 214 + (bloom.x - 214) * q * q - 2, ground - 7 - q * (ground - 7 - bloom.y), 4, 5.2, 0x4f9a4a) }
        Pixels.box(ctx, 216, 88, 12, 4, 0x4f9a4a); Pixels.box(ctx, 224, 84, 6, 4, 0x4f9a4a); Pixels.box(ctx, 202, 93, 11, 4, 0x4f9a4a); Pixels.box(ctx, 199, 89, 6, 4, 0x4f9a4a)
        let s: CGFloat = 8 + 0.5 * CGFloat(wave(t * 2 + 0.3))
        for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(CGFloat, CGFloat)] { Pixels.box(ctx, bloom.x + dx * s - s / 2, bloom.y + dy * s - s / 2, s + 0.3, s + 0.3, 0xff6f9c) }
        Pixels.box(ctx, bloom.x - s / 2, bloom.y - s / 2, s, s, 0xffc83d)
        me(ctx, x, lean: -4 + 2 * pump, sy: sy)
        // Out of the tip of the trunk, over in an arc, and splashing off the petals.
        for i in 0..<14 {
            let p = (t * 2 + Double(i) / 14).truncatingRemainder(dividingBy: 1), side: CGFloat = i % 2 == 0 ? 2 : -2, d: CGFloat = i % 3 == 0 ? 6 : 4.5
            Pixels.box(ctx, x + 11 + (bloom.x - x - 11) * CGFloat(p) - d / 2, 86 + (bloom.y - 90) * CGFloat(p) - 62 * 4 * CGFloat(p * (1 - p)) + side - d / 2, d, d, [0x9ad8ff, 0x6cc0f7, 0xc4e8ff][i % 3])
        }
        for i in 0..<6 {
            let p = (t * 2 + Double(i) / 6).truncatingRemainder(dividingBy: 1), side: CGFloat = i % 2 == 0 ? 1 : -1
            Pixels.box(ctx, bloom.x + side * (8 + 16 * CGFloat(p)), bloom.y - 10 - 12 * CGFloat(sin(.pi * p)) + 26 * CGFloat(p * p), 3.5, 3.5, 0x9ad8ff, opacity: 1 - p)
        }
    }

    /// Gungun rolls from one bamboo to the other and back.
    private static func roll(_ ctx: GraphicsContext, _ t: Double) {
        let far: CGFloat = 66, half: CGFloat = 27, x = far * CGFloat(wave(t)), a = Double(x / half)
        for side in [CGFloat(-1), 1] {
            // Hit a quarter or three quarters of the way through; it is still by the next time.
            let since = (t - (side > 0 ? 0.22 : 0.72) + 1).truncatingRemainder(dividingBy: 1), foot = 150 + side * (far + half + 9)
            let c = ctx.about(foot, ground, turn: Double(side) * 13 * sin(since * 22) * exp(-since * 5))
            for j in 0..<6 { let y = ground - CGFloat(j + 1) * 16; Pixels.box(c, foot - 4, y, 8, 15, 0x5fae55); Pixels.box(c, foot - 4, y, 2.6, 15, 0x86cc72); Pixels.box(c, foot - 5, y + 13, 10, 3, 0x3f8443) }
            for (y, d) in [(22, 1), (40, -1), (58, 1)] as [(CGFloat, CGFloat)] { Pixels.box(c, foot + (d > 0 ? 5 : -17), y, 12, 4, 0x4f9a4a); Pixels.box(c, foot + (d > 0 ? 13 : -21), y + 4, 8, 4, 0x4f9a4a) }
        }
        // Lifted as its corners pass under it.
        let up = 22 * abs(cos(a)) + half * abs(sin(a)) - 22
        shadow(ctx, 150 + x)
        me(ctx, 150 + x, up: up, turn: a * 180 / .pi, shut: cos(a) < 0.5)
    }

    /// Longlong, up among the clouds, turns after a pearl that circles it.
    private static func pearl(_ ctx: GraphicsContext, _ t: Double) {
        clouds(ctx, t)
        let a = 2 * .pi * t, at = CGPoint(x: 150 + 72 * sin(a), y: 56 + 26 * cos(a))
        func ball() {
            // Behind, it is farther off.
            let s: CGFloat = 3 + 0.5 * CGFloat(cos(a))
            for (w, h, hex) in [(3, 7, 0xf0a63a), (5, 6, 0xf0a63a), (7, 3, 0xf0a63a), (6, 5, 0xf0a63a), (5, 5, 0xffe08a), (3, 3, 0xfff6d8)] as [(CGFloat, CGFloat, UInt32)] { Pixels.box(ctx, at.x - w * s / 2, at.y - h * s / 2, w * s, h * s, hex) }
        }
        for i in 1...6 {
            let b = a - Double(i) * 0.16, d = 6 - CGFloat(i) * 0.75
            if cos(b) < 0 { Pixels.box(ctx, 150 + 72 * sin(b) - d / 2, 56 + 26 * cos(b) - d / 2, d, d, 0xffc83d, opacity: 1 - Double(i) * 0.14) }
        }
        if cos(a) < 0 { ball() }
        me(ctx, 150 + 12 * sin(a - 0.5), up: 14 + 5 * CGFloat(wave(t * 2)), lean: 11 * sin(a - 0.4), look: CGPoint(x: 5 * sin(a), y: 5 * cos(a)))
        for i in 1...6 {
            let b = a - Double(i) * 0.16, d = 6 - CGFloat(i) * 0.75
            if cos(b) >= 0 { Pixels.box(ctx, 150 + 72 * sin(b) - d / 2, 56 + 26 * cos(b) - d / 2, d, d, 0xffc83d, opacity: 1 - Double(i) * 0.14) }
        }
        if cos(a) >= 0 { ball() }
    }

    /// Jiujiu fans its nine tails while foxfires leap over it from side to side.
    private static func foxfire(_ ctx: GraphicsContext, _ t: Double) {
        let sway = wave(t), up = 4 * CGFloat(abs(wave(t)))
        shadow(ctx, 150, up: up)
        var c = ctx
        c.translateBy(x: 150, y: ground - up); c.scaleBy(x: k, y: k); c.rotate(by: .degrees(3 * sway)); c.translateBy(x: -100, y: -160)
        // A wave runs through them from one side to the other.
        for i in PixelMascot.tailOrder { PixelMascot.tail(c.about(100, 126, turn: 9 * wave(t * 2 - Double(i) / 9), sy: 0.97 + 0.05 * wave(t * 2 - Double(i) / 9)), i) }
        me(ctx, 150, up: up, lean: 3 * sway, tails: false)
        let fire = ["...v...", "..vv...", "..vvv.v", "vvvpvvv", "vvpppvv", "vppcppv", ".vpcpv.", "..vvv.."]
        for i in 0..<4 {
            let p = (t + Double(i) / 4).truncatingRemainder(dividingBy: 1), s = CGFloat(min(1, sin(.pi * p) * 2.2)) * 3
            let x = 150 - 86 * cos(.pi * p), y = 92 - 76 * sin(.pi * p)
            for (j, row) in fire.enumerated() {
                for (n, ch) in row.enumerated() where ch != "." {
                    // It licks as it burns.
                    let flip = Int(t * 12 + Double(i)) % 2 == 0 ? n : 6 - n
                    Pixels.box(ctx, x + (CGFloat(flip) - 3.5) * s, y + (CGFloat(j) - 4) * s, s + 0.3, s + 0.3, ch == "v" ? 0x9a7bf0 : ch == "p" ? 0xff9ec4 : 0xfff3e2)
                }
            }
        }
    }
}
