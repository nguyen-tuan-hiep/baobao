import SwiftUI

// The events' scenes, beside Christmas's; each is a toy of its own. `t` is a clock for what never stops, and `taps` what
// the finger has done: every position is worked out from them, so nothing is stored between frames.

/// 春节: New Year's Eve at the temple gate. The mascot drums on a big red drum; a tap is a great beat that sends a firework up to the finger, where it
/// bursts about a New Year word, and sets off the firecrackers on the gate.
enum LunarNewYear {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Lunar New Year", note: "春节 · Drum up the fireworks",
        label: { _ in ("Mascot drumming under New Year fireworks", "Beats the drum and sends up a firework") },
        height: 196, rest: { _ in 0.25 }, still: 1.15, fall: .init(count: 34, size: CGSize(width: 5, height: 4), colors: [0xd8433a, 0xffc83d, 0xd8433a]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.lunarNewYear)

    /// The lion dance head the mascot wears.
    static let lion = Pixels.mirrored([
        "............y", "...........yg", ".ww....rrrryg", "wyyw.rrrrrrry", "wyywrrwwwrrrr", ".wwrrwwkwwrrr",
        "..rrrwwkwwrry", "..rrrrwwwrryy", ".wrrrrrrrrryy", "wwwwyyyyyyyyy", "wwwwwwwwwwwww", ".ww.ww.ww.ww.",
    ])
    private static let words = ["福", "春", "财", "喜", "乐", "吉"]
    private static let red: UInt32 = 0xe0483e, wine: UInt32 = 0xb93029, gold: UInt32 = 0xffc83d, amber: UInt32 = 0xd99a1e
    /// Each firework's two colours.
    private static let colors: [(UInt32, UInt32)] = [(0xff5a4f, 0xffc83d), (0xffc83d, 0xfff0b0), (0xff7eb6, 0xffd6e8), (0x35d0a5, 0xffe27a), (0x5cb8ff, 0xd8efff), (0xb98cff, 0xffc83d)]
    /// When after a tap the sticks come down, and when the firework bursts.
    private static let boom = 0.2, burst = 0.62

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 10, mid = size.width / 2, hit = taps.ago - boom

        // Pagodas in the distance, out to the screen's edges.
        for k in 0..<max(1, Int((mid - 110) / 92) + 1) {
            for side in [CGFloat(-1), 1] { pagoda(ctx, x: mid + side * (164 + CGFloat(k) * 92), ground: ground, tiers: (k + (side < 0 ? 0 : 1)) % 2 == 0 ? 3 : 2, t: t) }
        }

        // Far fireworks go off by themselves, now on one side, now on the other.
        for i in 0..<2 {
            let clock = t / 3.4 + Double(i) * 0.5 + 0.02, n = Int(clock.rounded(.down)), s = (clock - Double(n)) * 3.4
            let side: CGFloat = i == 0 ? -1 : 1
            firework(ctx, at: CGPoint(x: mid + side * (108 + CGFloat(n * 37 % 48)), y: 26 + CGFloat(n * 23 % 34)), from: ground - 30, s: s, burst: 0.7, radius: 26, kind: n + i * 2, faint: 0.6)
        }

        gate(ctx, mid: mid, ground: ground, t: t, hit: hit)
        for side in [CGFloat(-1), 1] { crackers(ctx, x: mid + side * 113, top: 47, side: side, t: t, hit: hit) }
        // A carpet up to the drum, on the ground.
        Pixels.box(ctx, 0, ground, size.width, 5, 0x8a6a5e)
        Pixels.box(ctx, mid - 72, ground - 5, 144, 7, wine); Pixels.box(ctx, mid - 72, ground - 5, 144, 3, gold)

        // The sticks take turns; at a tap both go up, come down together, and stay up for the firework.
        let beat = t * 2.6, busy = Double(Pixels.key(taps.ago, [(0, 0), (0.07, 1), (1.9, 1), (2.2, 0)]))
        let big = Double(Pixels.key(taps.ago, [(0, 0.5), (0.1, 1.15), (boom, 0), (0.36, 0), (0.62, 1.1), (1.7, 1), (2.1, 0.3)]))
        func raised(_ left: Bool) -> Double { abs(sin(beat + (left ? 0 : .pi / 2))) * 0.62 * (1 - busy) + big * busy }
        let up = (left: raised(true), right: raised(false))
        let stand = ground - (Pixels.flat ? 37 : 30), head = ground - 36, hop = hit > 0 ? Pixels.key(hit, [(0, -1.2), (0.16, 0.9), (0.4, 0)]) : 0, bob = CGFloat(abs(sin(beat))) * 0.3
        Pixels.mascot(ctx, x: mid - 50, ground: stand, rise: hop + bob, tilt: sin(beat) * 1.6,
                      hand: CGPoint(x: Pixels.flat ? 30 : 20, y: Pixels.flat ? 105 - up.left * 50 : 122 - up.left * 42), waving: Pixels.flat || up.right > 0.5, raised: 0.43 + up.right * 0.57,
                      happy: taps.ago > burst && taps.ago < 2.4, blink: Pixels.blink(t)) { m in
            Pixels.cells(m, lion[...], x: 35, y: 30, cell: 5, flat: Flat.lion)
        }

        // The drum gives under a beat, and the sticks lie over it.
        let give = hit > 0 ? CGFloat(sin(hit * 34) * exp(-hit * 7)) * 3.5 : 0
        drum(ctx, x: mid, top: head + give, ground: ground - 5)
        for left in [true, false] {
            let k = left ? up.left : up.right, side: CGFloat = left ? -1 : 1
            let hand = hand(left: left, up: k), held = CGPoint(x: mid - 50 + hand.x / 2, y: stand - 80 + hand.y / 2)
            let low = CGPoint(x: mid + side * 26, y: head - 2 + give), high = CGPoint(x: held.x + side * 7, y: held.y - 27)
            let p = CGFloat(min(1, max(0, k))), tip = CGPoint(x: low.x + (high.x - low.x) * p + side * sin(.pi * p) * 14, y: low.y + (high.y - low.y) * p)
            stick(ctx, from: held, to: tip)
        }
        if hit > 0, hit < 0.5 {
            // The sound of it.
            for side in [CGFloat(-1), 1] {
                for i in 0..<3 {
                    let a = -0.15 - Double(i) * 0.5, r = 54 + CGFloat(hit) * 50
                    Pixels.box(ctx, mid + side * CGFloat(cos(a)) * r - 2, stand + CGFloat(sin(a)) * r * 0.7, 4, 4, gold, opacity: 1 - hit * 2)
                }
            }
        }

        for (i, tap) in taps.recent.enumerated() where tap.ago > boom {
            let n = taps.count - taps.recent.count + i, at = CGPoint(x: min(size.width - 30, max(30, tap.at.x)), y: min(ground - 60, max(-20, tap.at.y)))
            firework(ctx, at: at, from: stand - 8, start: mid, s: tap.ago - boom, burst: burst - boom, radius: 70, kind: n, word: words[n % words.count])
        }
    }

    /// Where a hand is, in the mascot's box.
    private static func hand(left: Bool, up: Double) -> CGPoint {
        guard Pixels.flat else { return left ? CGPoint(x: 20, y: 122 - up * 42) : up > 0.5 ? CGPoint(x: 174, y: 86) : CGPoint(x: 170, y: 110) }
        let arm = left ? min(2.2, max(0.2, (45 + up * 50) / 50)) : 0.15 + 1.75 * (0.43 + up * 0.57)
        let p = MascotMark.hand(left: left, up: arm)
        return CGPoint(x: p.x, y: p.y - 8)
    }

    // MARK: Fireworks

    /// It climbs from `from`, bursts at `at`, and its sparks slow, sink and go out. `s` is how long ago it was let off.
    private static func firework(_ ctx: GraphicsContext, at: CGPoint, from: CGFloat, start: CGFloat? = nil, s: Double, burst: Double, radius: CGFloat, kind: Int, faint: Double = 1, word: String? = nil) {
        let (main, tip) = colors[kind % colors.count], cell: CGFloat = radius > 40 ? 4 : 3
        func spark(_ x: CGFloat, _ y: CGFloat, _ d: CGFloat, _ hex: UInt32, _ opacity: Double) {
            // Pixel sparks keep to a grid.
            if Pixels.flat { ctx.fill(Path(ellipseIn: CGRect(x: x - d / 2, y: y - d / 2, width: d, height: d)), with: .color(Color(hex: hex).opacity(opacity))) }
            else { Pixels.box(ctx, (x / cell).rounded() * cell, (y / cell).rounded() * cell, cell, cell, hex, opacity: opacity) }
        }
        guard s > 0 else { return }
        if s < burst {
            for i in 0..<7 {
                let q = min(1, max(0, s / burst - Double(i) * 0.05)), e = 1 - (1 - q) * (1 - q), x0 = start ?? at.x
                spark(x0 + (at.x - x0) * CGFloat(e), from + (at.y - from) * CGFloat(e), i == 0 ? 6 : 4.5 - CGFloat(i) * 0.4, i == 0 ? tip : gold, faint * (1 - Double(i) * 0.13))
            }
            return
        }
        let q = s - burst
        guard q < 2 else { return }
        let fade = Double(Pixels.key(q, [(0.7, 1), (1.6, 0)])) * faint
        if q < 0.16 { ctx.fill(Path(ellipseIn: CGRect(x: at.x - radius * 0.5, y: at.y - radius * 0.5, width: radius, height: radius)), with: .color(Color(hex: tip).opacity((0.16 - q) * 4 * faint))) }
        // A ball of two shells; a ring about a small one; or a willow, whose long trails hang down.
        let shape = kind % 3, willow = shape == 2
        let shells: [(count: Int, reach: CGFloat, hex: UInt32)] = shape == 0 ? [(16, 1, main), (10, 0.6, tip)] : shape == 1 ? [(20, 1, tip), (8, 0.45, main)] : [(14, 0.95, main), (8, 0.5, tip)]
        for (k, shell) in shells.enumerated() {
            for i in 0..<shell.count {
                let a = (Double(i) + Double(k) * 0.5) / Double(shell.count) * 2 * .pi
                for trail in 0..<(willow ? 7 : 5) {
                    let u = q - Double(trail) * (willow ? 0.075 : 0.045)
                    guard u > 0 else { break }
                    let r = radius * shell.reach * CGFloat(1 - exp(-u * 4.5)), sink = CGFloat(u * u) * radius * (willow ? 0.62 : 0.24)
                    // Near its end it glitters.
                    let glint = q > 0.8 && (i + trail + Int(q * 14)) % 3 == 0 ? 0.35 : 1
                    spark(at.x + CGFloat(cos(a)) * r, at.y + CGFloat(sin(a)) * r + sink, (radius > 40 ? 5 : 3.4) * (1 - CGFloat(trail) * 0.13), trail == 0 ? tip : shell.hex, fade * glint * (1 - Double(trail) * 0.17))
                }
            }
        }
        if let word {
            var c = ctx; c.opacity = Double(Pixels.key(q, [(1.3, 1), (1.9, 0)]))
            let grow = Pixels.key(q, [(0, 0.2), (0.2, 1.2), (0.34, 1)])
            c.translateBy(x: at.x, y: at.y); c.scaleBy(x: grow, y: grow)
            // On a red diamond, as it hangs on doors.
            var d = c; d.rotate(by: .degrees(45))
            Pixels.box(d, -15, -15, 30, 30, gold); Pixels.box(d, -13, -13, 26, 26, red)
            Pixels.han(c, word, x: 0, y: 0, size: 22, 0xffe08a)
        }
    }

    // MARK: The temple

    /// A tiled roof with turned-up ends: its eaves at `y`, `half` as wide each way and `tall`.
    private static func roof(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, half h: CGFloat, tall u: CGFloat, _ hex: UInt32, _ shade: UInt32, ridge: UInt32) {
        if Pixels.flat {
            var c = ctx
            c.translateBy(x: x, y: y)
            let p = Path { p in
                func at(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x * h, y: y * u) }
                p.move(to: at(-1, -0.62)); p.addCurve(to: at(-0.56, -1), control1: at(-0.84, -0.2), control2: at(-0.66, -0.5)); p.addLine(to: at(0.56, -1))
                p.addCurve(to: at(1, -0.62), control1: at(0.66, -0.5), control2: at(0.84, -0.2)); p.addQuadCurve(to: at(0.82, 0), control: at(0.96, 0)); p.addLine(to: at(-0.82, 0)); p.addQuadCurve(to: at(-1, -0.62), control: at(-0.96, 0)); p.closeSubpath()
            }
            Flat.shaded(c, p, hex, shade, dx: 0, dy: u * 0.2)
            c.box(-h * 0.6, -u - 3, h * 1.2, 6, 3, ridge)
        } else {
            let n = max(2, Int((u / 4).rounded())), g = { (v: CGFloat) in (v / 4).rounded() * 4 }
            for r in 0..<n {
                let w = g(h * (0.56 + 0.36 * pow(CGFloat(r) / CGFloat(n - 1), 1.5)))
                Pixels.box(ctx, x - w, y - CGFloat(n - r) * 4, w * 2, 4.3, r == n - 1 ? shade : hex)
            }
            let e = g(h * 0.92)
            for side in [CGFloat(-1), 1] { for i in 0..<2 { Pixels.box(ctx, x + side * (e + 2 + CGFloat(i) * 4) - 2, y - 8 - CGFloat(i) * 4, 4.3, 8, i == 0 ? shade : hex) } }
            Pixels.box(ctx, x - g(h * 0.6), y - CGFloat(n) * 4 - 4, g(h * 0.6) * 2, 4.3, ridge)
        }
    }

    private static func gate(_ ctx: GraphicsContext, mid: CGFloat, ground: CGFloat, t: Double, hit: Double) {
        let leaf: UInt32 = 0x2f9c86, dark: UInt32 = 0x1f7467
        for side in [CGFloat(-1), 1] {
            Pixels.box(ctx, mid + side * 84 - 6, 50, 12, ground - 50, red); Pixels.box(ctx, mid + side * 84 + 2, 50, 4, ground - 50, wine)
            Pixels.box(ctx, mid + side * 84 - 9, ground - 10, 18, 10, 0xb9a79c)
        }
        Pixels.box(ctx, mid - 96, 50, 192, 14, wine); Pixels.box(ctx, mid - 96, 50, 192, 9, red)
        for i in 0..<12 where i != 5 && i != 6 { Pixels.box(ctx, mid - 86 + CGFloat(i) * 15, 53, 5, 4, gold) }
        for i in 0..<9 { Pixels.box(ctx, mid - 84 + CGFloat(i) * 20, 42, 8, 8, i % 2 == 0 ? 0x3f7fc4 : gold) }
        roof(ctx, x: mid, y: 44, half: 122, tall: 24, leaf, dark, ridge: gold)
        Pixels.box(ctx, mid - 34, 10, 68, 12, red); roof(ctx, x: mid, y: 13, half: 56, tall: 14, leaf, dark, ridge: gold)
        // The plaque, over both.
        Pixels.box(ctx, mid - 27, 13, 54, 25, gold); Pixels.box(ctx, mid - 24, 16, 48, 19, 0x7c211c); Pixels.han(ctx, "新年", x: mid, y: 25.5, size: 17, 0xffe08a)
        for side in [CGFloat(-1), 1] {
            var l = ctx
            l.translateBy(x: mid + side * 62, y: 64)
            l.rotate(by: .degrees(sin(t * 1.6 + Double(side)) * 5 + (hit > 0 ? sin(hit * 13) * 13 * exp(-hit * 2) : 0)))
            l.fill(Path(ellipseIn: CGRect(x: -26, y: -8, width: 52, height: 52)), with: .color(Color(hex: 0xffb52e).opacity(0.16 + 0.03 * sin(t * 5))))
            Pixels.cells(l, MidAutumn.lantern[...], x: -16, y: 2, flat: Flat.lantern)
        }
    }

    private static func pagoda(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, tiers: Int, t: Double) {
        let wall: UInt32 = 0x4d5a7c, tile: UInt32 = 0x36415f
        for i in 0..<tiers {
            let w = 25 - CGFloat(i) * 6, floor = ground - CGFloat(i) * 32
            Pixels.box(ctx, x - w, floor - 26, w * 2, 26, wall)
            for dx in i == tiers - 1 ? [CGFloat(0)] : [-0.5, 0.5] {
                Pixels.box(ctx, x + dx * w - 4, floor - 18, 8, 10, 0xffd166, opacity: 0.8 + 0.2 * sin(t * 1.3 + Double(i) * 2 + Double(x + dx)))
            }
        }
        for i in 0..<tiers { roof(ctx, x: x, y: ground - CGFloat(i) * 32 - 22, half: 38 - CGFloat(i) * 7, tall: 12, tile, 0x2a334c, ridge: tile) }
        Pixels.box(ctx, x - 2, ground - CGFloat(tiers) * 32 - 14, 4, 14, tile)
    }

    /// A string of firecrackers from the eaves; a great beat sets them off.
    private static func crackers(_ ctx: GraphicsContext, x: CGFloat, top: CGFloat, side: CGFloat, t: Double, hit: Double) {
        let live = hit > 0 && hit < 1.5
        var c = ctx
        c.translateBy(x: x, y: top)
        c.rotate(by: .degrees(sin(t * 1.8 + Double(side)) * 3 + (live ? sin(hit * 40) * 5 * (1 - hit / 1.5) : 0)))
        Pixels.box(c, -1, 0, 2, 78, amber)
        for i in 0..<9 {
            for s in [CGFloat(-1), 1] {
                var k = c
                k.translateBy(x: 0, y: 8 + CGFloat(i) * 8); k.rotate(by: .degrees(Pixels.flat ? Double(s) * -28 : 0))
                Pixels.box(k, s > 0 ? 1 : -10, -2, 9, 5.5, i % 2 == 0 ? red : wine); Pixels.box(k, s > 0 ? 8 : -10, -2, 2, 5.5, gold)
            }
        }
        Pixels.box(c, -5, 78, 10, 6, gold); Pixels.box(c, -3, 84, 6, 9, red)
        guard live else { return }
        // They go off from the bottom up, in flashes and scraps of red paper.
        let run = 82 - CGFloat(hit / 1.5) * 76
        for i in 0..<3 where (Int(hit * 22) + i) % 2 == 0 {
            let r: CGFloat = i == 0 ? 9 : 6
            let at = CGPoint(x: CGFloat((i * 7 + Int(hit * 22) * 5) % 17) - 8, y: run + CGFloat(i) * 7 - 6)
            if Pixels.flat { c.fill(Sparkle().path(in: CGRect(x: at.x - r, y: at.y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: i == 0 ? 0xfff0b0 : gold))) }
            else { Pixels.box(c, at.x - r / 2, at.y - 1.5, r, 3, gold); Pixels.box(c, at.x - 1.5, at.y - r / 2, 3, r, 0xfff0b0) }
        }
        for i in 0..<12 {
            let u = hit - Double(i) * 0.1
            guard u > 0, u < 0.8 else { continue }
            Pixels.box(ctx, x + CGFloat(i * 29 % 23 - 11) * CGFloat(0.5 + u * 3), top + 82 - CGFloat(i) * 6 + CGFloat(-30 * u + 150 * u * u), 4, 3, i % 3 == 0 ? gold : red, opacity: 1 - u)
        }
    }

    // MARK: The drum

    private static func drum(_ ctx: GraphicsContext, x: CGFloat, top: CGFloat, ground: CGFloat) {
        for side in [CGFloat(-1), 1] { Pixels.box(ctx, x + side * 32 - 4, top + 8, 8, ground - top - 8, 0x7a4426) }
        if Pixels.flat {
            let h = ground - top - 3
            var c = ctx
            c.translateBy(x: x, y: top)
            let barrel = Path { p in
                p.move(to: CGPoint(x: -47, y: 0)); p.addQuadCurve(to: CGPoint(x: -43, y: h - 4), control: CGPoint(x: -58, y: h / 2)); p.addQuadCurve(to: CGPoint(x: 43, y: h - 4), control: CGPoint(x: 0, y: h + 7))
                p.addQuadCurve(to: CGPoint(x: 47, y: 0), control: CGPoint(x: 58, y: h / 2)); p.closeSubpath()
            }
            Flat.shaded(c, barrel, red, wine, dx: 11, dy: 0)
            c.oval(0, 0, 48, 7.5, 0x7c211c); c.oval(0, -1.5, 46.5, 6.6, 0xe7b878); c.oval(0, -1.5, 34, 4.3, 0xd69c55)
            for i in 0..<11 { let a = CGFloat(i - 5) / 5.6; c.dot(a * 50, 6.5 + 6 * (1 - a * a), 1.9, gold) }
            c.dot(0, h * 0.64, 8.5, gold); Pixels.han(c, "福", x: 0, y: h * 0.64, size: 12, wine)
        } else {
            let rows = Int((ground - top - 4) / 4)
            for r in 0..<rows {
                let w: CGFloat = r == 0 || r == rows - 1 ? 48 : 52
                Pixels.box(ctx, x - w, top + CGFloat(r) * 4, w * 2, 4.3, r == rows - 1 ? wine : red); Pixels.box(ctx, x + w - 8, top + CGFloat(r) * 4, 8, 4.3, wine)
            }
            Pixels.box(ctx, x - 48, top - 4, 96, 5, 0xe7b878); Pixels.box(ctx, x - 48, top, 96, 4, 0x7c211c)
            for i in 0..<12 { Pixels.box(ctx, x - 45 + CGFloat(i) * 8, top + 5, 3, 3, gold) }
            Pixels.box(ctx, x - 9, top + 10, 18, 18, gold); Pixels.han(ctx, "福", x: x, y: top + 19, size: 14, wine)
        }
    }

    private static func stick(_ ctx: GraphicsContext, from a: CGPoint, to b: CGPoint) {
        if Pixels.flat {
            ctx.stroke(Path { $0.move(to: a); $0.addLine(to: b) }, with: .color(Color(hex: 0xb8703c)), style: StrokeStyle(lineWidth: 3.6, lineCap: .round))
            ctx.dot(b.x, b.y, 4, red); ctx.dot(b.x - 1, b.y - 1, 1.4, 0xff9a8f)
        } else {
            let n = max(1, Int(max(abs(b.x - a.x), abs(b.y - a.y)) / 3))
            for i in 0...n { let k = CGFloat(i) / CGFloat(n); Pixels.box(ctx, a.x + (b.x - a.x) * k - 2, a.y + (b.y - a.y) * k - 2, 4, 4, 0xb8703c) }
            Pixels.box(ctx, b.x - 4, b.y - 4, 8, 8, red)
        }
    }
}

/// 端午节: a dragon boat race down a river, against a crew of zongzi. Each tap is a hard stroke; stop, and they pull ahead.
enum DragonBoat {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Dragon Boat", note: "端午节 · Race the zongzi",
        label: { _ in ("Mascot racing a dragon boat", "Rows harder") },
        still: 1.2, fall: .init(count: 18, size: CGSize(width: 10, height: 3), colors: [0x4f9a4a, 0x7dbb5e]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.dragonBoat)

    static let zongzi = Pixels.mirrored(["....g", "...gg", "...gG", "..ggg", "..ccc", ".gggg", ".gegg", "ggggg"])
    private static let head = [
        "....y..y....", "...yggyy....", "..gggggg.y..", ".ggwegggyy..", "ggggggggg...", "rrggggggyy..", ".wwrggggg...", "rrrrgggggyy.", "....ggggggg.", ".....ggggggg",
    ]
    private static let tail = ["....gg", "...ggy", "..ggy.", ".ggg..", "gggg.."]

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let water = size.height - 26, mid = size.width / 2
        // A stroke's push comes at once and wears off; what it carried the boat stays.
        var push = 0.0, run = t * 26, stroke = t * 2.6
        for tap in taps.recent {
            push += Double(Pixels.key(tap.ago, [(0, 0), (0.35, 1)])) * exp(-max(0, tap.ago - 0.35) * 0.55)
            stroke += 2 * .pi * Double(Pixels.key(tap.ago, [(0, 0), (0.45, 1)]))
            run += 70 * (1 - exp(-tap.ago * 1.6))
        }
        // Forgotten taps have all run their course: they still count.
        run += Double(taps.count - taps.recent.count) * 70
        // How far ahead: 0 behind the zongzi, 1 well clear of them.
        let lead = CGFloat(1 - exp(-push * 0.36))

        // The hills on the far bank, two ranges at two speeds.
        for (depth, hex, tall) in [(0.25, UInt32(0x9cc9b8), 38.0), (0.5, 0x7bb58c, 22)] {
            func rise(_ world: Double) -> CGFloat { CGFloat((sin(world * 0.021) + sin(world * 0.05 + 1.3) * 0.5 + 1.5) / 3 * tall) + 4 }
            if Pixels.flat { Flat.strip(ctx, to: size.width, bottom: water - 4, hex, opacity: 0.55) { water - 8 - rise((Double($0) - run * depth) * (tall / 30)) }; continue }
            for i in 0...Int(size.width / 8) {
                let at = Double(i) * 8 - (run * depth).truncatingRemainder(dividingBy: 8), k = floor(run * depth / 8)
                let world = (Double(i) - k) * 8 * (tall / 30)
                let h = CGFloat(((sin(world * 0.021) + sin(world * 0.05 + 1.3) * 0.5 + 1.5) / 3 * tall / 4).rounded()) * 4 + 4
                // Drifting right as the boats go left.
                Pixels.box(ctx, CGFloat(at + 2 * (run * depth).truncatingRemainder(dividingBy: 8)) - 8, water - 8 - h, 8.4, h, hex, opacity: 0.55)
            }
        }
        waves(ctx, size, y: water - 8, run: run * 0.8)

        // The zongzi's boat, further off and smaller, ahead until it's overtaken.
        var far = ctx
        far.translateBy(x: mid - 108 + lead * 222 + CGFloat(sin(t * 0.6)) * 7, y: water - 2); far.scaleBy(x: 0.62, y: 0.62)
        let theirs = t * 4, dip = CGFloat(sin(theirs)) * 2
        for i in 0..<3 {
            let hop = CGFloat(abs(sin(theirs / 2 + Double(i) * 0.6))) * 5
            Pixels.cells(far, zongzi[...], x: CGFloat(i) * 44 - 62, y: -52 - hop - dip, flat: Flat.zongzi)
            var oar = far
            oar.translateBy(x: CGFloat(i) * 44 - 58, y: -22 - dip); oar.rotate(by: .degrees(26 + cos(theirs) * 24))
            Pixels.box(oar, -2, -6, 4, 34, 0x9a5a2a); Pixels.box(oar, -4, 22, 8, 10, 0xd99a1e)
        }
        hull(far, x: 0, deck: -18 - dip, paint: 0x4585e6, dark: 0x173f7d)
        waves(ctx, size, y: water, run: run)

        // The mascot's boat.
        let hard = taps.ago < 0.5, bob = CGFloat(sin(stroke)) * 2, boat = mid + 58 - lead * 100, deck = water - 10 - bob, x = boat - 50
        let hand = CGPoint(x: 6 + cos(stroke) * 16, y: 112 + sin(stroke) * 10)
        Pixels.mascot(ctx, x: x, ground: water + 2 - bob, lean: CGFloat(-cos(stroke)) * (hard ? 0.9 : 0.35), hand: hand, happy: push > 0.8, blink: Pixels.blink(t)) { m in
            Pixels.box(m, 40, 74, 121, 10, 0xd8433a)
            Pixels.box(m, 160, 72 - CGFloat(sin(stroke)) * 4, 12, 7, 0xd8433a); Pixels.box(m, 164, 80, 12, 7, 0xa82a24)
        }
        hull(ctx, x: boat, deck: deck, paint: 0xd8433a, dark: 0xa82a24)
        var oar = ctx
        oar.translateBy(x: x + hand.x / 2, y: water - 78 - bob + hand.y / 2); oar.rotate(by: .degrees(22 + cos(stroke) * 22))
        Pixels.box(oar, -2, -14, 4, 40, 0x9a5a2a); Pixels.box(oar, -5, 24, 10, 14, 0xd99a1e)
        // Spray from the blade and the bow, by how hard it's going.
        for i in 0..<Int(min(14, push * 5)) {
            let p = (t * 1.9 + Double(i) * 0.37).truncatingRemainder(dividingBy: 1), bow = i % 2 == 0
            Pixels.box(ctx, (bow ? boat - 84 : x + 4) + CGFloat(p) * CGFloat(20 + i * 4), water + 4 - CGFloat(sin(.pi * p)) * CGFloat(9 + i * 5 % 16), 4, 4, i % 3 == 0 ? 0xb7dcf6 : 0x7cc4ff, opacity: 1 - p * 0.6)
        }
        waves(ctx, size, y: water + 8, run: run * 1.3)
        waves(ctx, size, y: water + 17, run: run * 1.6)

        for tap in taps.recent where tap.ago < 1 {
            var c = ctx; c.opacity = Double(Pixels.key(tap.ago, [(0.6, 1), (1, 0)]))
            Pixels.han(c, "加油！", x: x + 66, y: water - 66 - CGFloat(tap.ago) * 22, size: 17 * Pixels.key(tap.ago, [(0, 0.4), (0.15, 1.15), (0.25, 1)]), 0xd8433a)
        }
    }

    private static func hull(_ ctx: GraphicsContext, x: CGFloat, deck: CGFloat, paint: UInt32, dark: UInt32) {
        if Pixels.flat { Flat.hull(ctx, x: x, deck: deck, paint: paint, dark: dark) } else {
            for (i, (inset, hex)) in [(CGFloat(0), UInt32(0xffc83d)), (2, paint), (5, paint), (12, dark)].enumerated() {
                Pixels.box(ctx, x - 74 + inset, deck + CGFloat(i) * 5, 148 - inset * 2, 5.3, hex)
            }
            for i in 0..<9 { Pixels.box(ctx, x - 62 + CGFloat(i) * 15, deck + 7, 5, 5, 0xffc83d) }
        }
        Pixels.cells(ctx, head[...], x: x - 104, y: deck - 32, flat: Flat.dragon)
        Pixels.cells(ctx, tail[...], x: x + 66, y: deck - 15, flat: Flat.dragonTail)
    }

    /// A line of water sliding past to the right.
    private static func waves(_ ctx: GraphicsContext, _ size: CGSize, y: CGFloat, run: Double) {
        let span = Double(size.width) + 44
        for i in 0..<Int(span / 22) {
            let x = (Double(i) * 22 + run).truncatingRemainder(dividingBy: Double(Int(span / 22)) * 22) - 22
            Pixels.box(ctx, CGFloat(x), y + CGFloat(i % 2) * 3, i % 3 == 0 ? 20 : 13, 3, i % 3 == 1 ? 0x7cc4ff : 0x4aa8e0)
        }
    }
}

/// 中秋节: the mascot rocks in a crescent moon, with the jade rabbit pounding on its cloud. A tap lets a sky lantern go
/// from there, with a word of the festival on it.
enum MidAutumn {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Mid-Autumn", note: "中秋节 · Lanterns by the moon",
        label: { _ in ("Mascot rocking in a crescent moon", "Lets a lantern go") },
        still: 1.2, fall: .init(count: 34, size: CGSize(width: 4, height: 4), colors: [0xffc83d, 0xf0a030]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.midAutumn)

    static let lantern = ["...yy...", ".rrrrrr.", "rryrryrr", "rryrryrr", "rryrryrr", ".rrrrrr.", "...yy...", "...y...."]
    private static let cake = ["..YYYYYYYY..", ".YnYnYYnYnY.", "YYYYYYYYYYYY", "nYnYnYnYnYnY", ".nnnnnnnnnn."]
    private static let rabbit = ["..w.w...", "..w.w...", "..www...", ".swwew..", ".swwwww.", "swwwww..", "swwwwww.", "sswwww.."]
    private static let cloud = ["....wwww......", "..wwwwwwww.ww.", ".wwwwwwwwwwwww", "wwwwwwwwwwwwww", ".ssssssssssss."]
    private static let sky = [".oooooo.", "oyyyyyyo", "oyyyyyyo", "oyyyyyyo", "oyyyyyyo", ".oyyyyo.", ".OOOOOO.", "...yy..."]
    private static let words = ["月", "圆", "家", "饼", "兔", "乐"]

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let mid = size.width / 2, side = max(88, min(size.width * 0.33, 170))
        for i in 0..<Int(size.width / 26) {
            let on = 0.35 + 0.65 * abs(sin(t * 0.9 + Double(i) * 1.7))
            Pixels.box(ctx, CGFloat(i * 26 + i * i * 7 % 19), CGFloat(6 + i * 41 % 66), 3, 3, 0xf0b93a, opacity: on * 0.8)
        }
        // Lanterns let go long ago, far off.
        for i in 0..<4 {
            let p = (t * 0.035 + Double(i) * 0.27).truncatingRemainder(dividingBy: 1)
            var c = ctx; c.opacity = 0.75 * sin(.pi * p)
            c.drawLayer { Pixels.cells($0, sky[...], x: size.width * (0.06 + 0.27 * CGFloat(i)) + CGFloat(sin(t * 0.5 + Double(i))) * 5, y: size.height * CGFloat(1 - p) - 20, cell: 1.6, flat: Flat.sky) }
        }

        // The rabbit pounds rice in its mortar on one cloud; mooncakes wait on the other.
        let drift = CGFloat(sin(t * 0.7)) * 4, beat = abs(sin(t * 3.2))
        let left = mid - side - 26 + drift, right = mid + side - 26 - drift
        Pixels.cells(ctx, cloud[...], x: left, y: 96, flat: Flat.cloud)
        Pixels.cells(ctx, rabbit[...], x: left + 4, y: 72 + CGFloat(beat) * 2, cell: 3.4, flat: Flat.rabbit)
        Pixels.box(ctx, left + 36, 88, 16, 12, 0x9a5a2a); Pixels.box(ctx, left + 34, 86, 20, 4, 0xb87440)
        Pixels.box(ctx, left + 42, 64 + CGFloat(beat) * 10, 4, 20, 0x6b3a1c); Pixels.box(ctx, left + 28, 80 + CGFloat(beat) * 5, 15, 4, 0xeaf4fb)
        Pixels.cells(ctx, cloud[...], x: right, y: 82, flat: Flat.cloud)
        for i in 0..<2 { Pixels.cells(ctx, cake[...], x: right + 12, y: 69 - CGFloat(i) * 13, cell: 2.8, flat: Flat.mooncake) }

        // The crescent, a cradle hung from above the picture. Each tap pushes it the way it is going, from where it is: a push
        // starts at nothing and adds to the ones before, so the moon never jumps.
        let push = taps.recent.reduce(0) { $0 + (cos((t - $1.ago) * 1.5) < 0 ? -14 : 14) * exp(-$1.ago * 0.7) * sin($1.ago * 1.5) }
        let swing = sin(t * 1.5) * 4 + 12 * tanh(push / 12)
        // Its arms go up and come down again; more taps keep them up.
        let up = taps.recent.map { Pixels.key($0.ago, [(0, 0), (0.25, 1), (1.3, 1), (1.6, 0)]) }.max() ?? 0, low: CGFloat = Pixels.flat ? 142 : 104
        var m = ctx
        m.translateBy(x: mid, y: -40); m.rotate(by: .degrees(swing)); m.translateBy(x: 0, y: 124)
        m.fill(Path(ellipseIn: CGRect(x: -74, y: -64, width: 148, height: 134)), with: .color(Color(hex: 0xffd76a).opacity(0.14)))
        // Sitting down in it, feet out of sight; it leans against the swing to keep its seat.
        Pixels.mascot(m, x: -45, ground: Pixels.flat ? 32 : 35, tilt: -swing * 0.7, hand: up > 0 ? CGPoint(x: 4, y: low + (62 + sin(t * 12) * 8 - low) * up) : nil, waving: up > (Pixels.flat ? 0 : 0.5), raised: up, happy: taps.ago < 2.5, blink: Pixels.blink(t))
        if Pixels.flat { Flat.moon(m) } else {
            for j in -14...14 {
                for i in -14...14 {
                    let x = Double(i) * 4, y = Double(j) * 4
                    guard x * x + y * y <= 57 * 57, (x - 5) * (x - 5) + (y + 27) * (y + 27) > 51 * 51 else { continue }
                    Pixels.box(m, CGFloat(x), CGFloat(y), 4.3, 4.3, x * x + y * y > 51 * 51 && y > x ? 0xf5cf63 : 0xffe08a)
                }
            }
            for (x, y) in [(-34, 30), (-6, 42), (24, 34)] { Pixels.box(m, CGFloat(x), CGFloat(y), 8, 5, 0xf0c553) }
        }

        for (i, tap) in taps.recent.enumerated() where tap.ago < 8 {
            let q = tap.ago, pop = Pixels.key(q, [(0, 0.2), (0.2, 1.15), (0.35, 1)]), number = taps.count - taps.recent.count + i
            let x = tap.at.x + CGFloat(sin(q * 1.6)) * 7, y = tap.at.y - CGFloat(max(0, q - 0.3)) * 24
            var c = ctx; c.opacity = min(1, max(0, Double(y + 100) / 60)) * Double(Pixels.key(q, [(7, 1), (8, 0)]))
            c.translateBy(x: x, y: y); c.scaleBy(x: pop, y: pop); c.rotate(by: .degrees(sin(q * 1.6) * 5))
            c.drawLayer { l in
                l.fill(Path(ellipseIn: CGRect(x: -30, y: -28, width: 60, height: 60)), with: .color(Color(hex: 0xffb52e).opacity(0.18 + 0.05 * sin(t * 7))))
                Pixels.cells(l, sky[...], x: -16, y: -16, flat: Flat.sky)
                Pixels.han(l, words[number % words.count], x: 0, y: -2, size: 18, 0xa82a24)
            }
        }
    }
}

/// 万圣节: a dressing-up box. Each tap goes off in a puff of smoke, and the mascot comes out as something else: a witch
/// who flies off and back, a pumpkin that rolls, a ghost that fades, a vampire who scatters into bats.
enum Halloween {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Halloween", note: "万圣节 · A new costume each tap",
        label: { ("Mascot dressed as a " + ["witch", "pumpkin", "ghost", "vampire"][$0 % 4], "Changes costume") },
        rest: { _ in 0.7 }, fall: .init(count: 24, size: CGSize(width: 7, height: 5), colors: [0xf08a24, 0x6a45a8, 0xc9651a]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.halloween)

    private static let pumpkin = Pixels.mirrored(["......g", ".....gG", "..oooOo", ".oooOoo", "oooOooo", "ooyOooo", "oyyyooy", "oooOooo", "oyyyyyy", "ooyyOyy", ".oooOoo", "..oooOo"])
    private static let tomb = Pixels.mirrored(["..ttt", ".tttt", "ttttt", "ttTTT", "ttttt", "ttTTT", "ttttt", "ttttt", "ttttt"])
    static let hat = Pixels.mirrored([
        "............p", "...........pp", "...........pp", "..........ppp", ".........pppp", ".........pppp", "........ppppp", ".......pppppp", ".......oooooo", "ppppppppppppp", ".PPPPPPPPPPPP",
    ])
    static let bats = [["p.....p", "pp.p.pp", ".ppppp.", "..ppp.."], ["..p.p..", ".ppppp.", "ppppppp", "p.....p"]]
    /// A sheet in 10-unit cells, with two holes the mascot looks out of.
    private static let sheet = Pixels.mirrored([".....www", "...wwwww", "..wwwwww", ".swwwwww", ".swwwwww", "swww...w", "swww...w", "swww...w", "swwwwwww", "swwwwwww", "swwwwwww", "swwwwwww"])
    private static let shell = Pixels.mirrored(["oO..Oo..", "oOooOooo", ".OooOooo", "..ooOooo"])
    private static let lid = Pixels.mirrored([".......g", ".......G", "....ooOo", "..ooOooo"])

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 12, mid = size.width / 2
        // The graveyard: a moon, stones and lit pumpkins to either side.
        Pixels.ball(ctx, x: mid + 66, y: 38, r: 27, lit: 0xffe9a8, shade: 0xffe08a)
        for (dx, stone) in [(-170.0, true), (-124, false), (-76, true), (78, false), (128, true), (172, false)] as [(CGFloat, Bool)] where abs(dx) < mid + 10 {
            if stone { Pixels.cells(ctx, tomb[...], x: mid + dx - 15, y: ground - 27, cell: 3, flat: Flat.tomb) } else {
                let glow = 0.16 + 0.06 * sin(t * 8 + dx) * sin(t * 5)
                ctx.fill(Path(ellipseIn: CGRect(x: mid + dx - 27, y: ground - 40, width: 54, height: 50)), with: .color(Color(hex: 0xffb52e).opacity(glow)))
                Pixels.cells(ctx, pumpkin[...], x: mid + dx - 17, y: ground - 29, cell: 2.4, flat: Flat.pumpkin)
            }
        }
        Pixels.box(ctx, 0, ground, size.width, 3, 0x6a45a8, opacity: 0.35)

        // The change happens inside the smoke.
        let s = taps.ago, changed = s > 0.14
        let costume = (taps.count + (changed ? 0 : 3)) % 4, since = changed ? s : 99
        switch costume {
        case 0: witch(ctx, width: size.width, ground: ground, t: t, since: since)
        case 1: roll(ctx, width: size.width, ground: ground, t: t, since: since)
        case 2: ghost(ctx, mid: mid, ground: ground, t: t, since: since)
        default: vampire(ctx, mid: mid, ground: ground, t: t, since: since)
        }
        if s < 0.75 {
            for i in 0..<11 {
                let a = Double(i) * 2.4, far = Double(Pixels.key(s, [(0, 6), (0.5, 46)])) * (0.5 + Double(i % 3) * 0.3)
                var c = ctx; c.opacity = Double(Pixels.key(s, [(0.2, 1), (0.75, 0)]))
                c.drawLayer { Pixels.ball($0, x: mid + CGFloat(cos(a) * far * 1.3), y: ground - 36 + CGFloat(sin(a) * far) - CGFloat(s) * 16, r: Pixels.key(s, [(0, 9), (0.3, 20), (0.75, 8)]), lit: i % 2 == 0 ? 0xc9b8ea : 0xa98fdc, shade: 0x8a6cc8) }
            }
        }
    }

    private static func bat(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, t: Double) {
        // A layer, so a fading bat fades as one, not cell over cell.
        let beat = Int(t * 8) % 2
        ctx.drawLayer { Pixels.cells($0, bats[beat][...], x: x, y: y, cell: 3, flat: Flat.bats[beat]) }
    }

    private static func ghost(_ ctx: GraphicsContext, mid: CGFloat, ground: CGFloat, t: Double, since s: Double) {
        // It drifts about, thin air for a moment and then BOO, big and close.
        let boo = Pixels.key(s, [(0.9, 0), (1.5, 0), (1.62, 1), (2.1, 1), (2.4, 0)])
        var c = ctx
        c.opacity = Double(Pixels.key(s, [(0.6, 1), (1, 0.12), (1.5, 0.12), (1.6, 1)]))
        c.translateBy(x: mid + CGFloat(sin(t * 0.9)) * 22 * (1 - boo), y: ground - 6 - CGFloat(sin(t * 1.8)) * 5); c.scaleBy(x: 1 + boo * 0.35, y: 1 + boo * 0.35)
        c.drawLayer { l in
            Pixels.mascot(l, x: -50, ground: -6, tilt: sin(t * 1.3) * 5, flying: true, happy: s > 1.5 && s < 2.8, blink: Pixels.blink(t)) { m in
                Pixels.cells(m, sheet[...], x: 20, y: Pixels.flat ? 28 : 40, cell: 10, flat: Flat.sheet(t: t))
                if Pixels.flat { return }
                // The hem ripples.
                for i in 0..<8 { Pixels.box(m, 20 + CGFloat(i) * 20, 159, 20, 7 + CGFloat(sin(t * 4 + Double(i) * 1.2)) * 6, i % 2 == 0 ? 0xeaf4fb : 0xb7d0ee) }
            }
        }
    }

    private static func witch(_ ctx: GraphicsContext, width: CGFloat, ground: CGFloat, t: Double, since s: Double) {
        // Up, away off the left edge, back in from the right, one loop, and it hovers.
        let out = Double(width) / 2 + 70
        let x = s < 1.5 ? Pixels.key(s, [(0.7, 0), (1.5, -out)]) : Pixels.key(s, [(1.5, out), (2.7, 0)])
        let hover = CGFloat(sin(t * 2.4)) * 3, up = Pixels.key(s, [(0.25, 4), (0.7, 20)])
        let swoop = s < 1.5 ? 0 : Pixels.key(s, [(1.5, 24), (2.1, -12), (2.7, 0)])
        let loop = s > 2.8 && s < 3.6 ? Double(Pixels.key(s, [(2.8, 0), (3.6, -360)])) : 0
        // Stars trail from the bristles while it's off.
        if s > 0.7 && s < 3.7 {
            for i in 0..<7 {
                let p = (s * 1.5 + Double(i) / 7).truncatingRemainder(dividingBy: 1)
                Pixels.box(ctx, width / 2 + x + 52 + CGFloat(p) * 60, ground - 24 - up - swoop + CGFloat(i * 11 % 17), 4, 4, i % 2 == 0 ? 0xffc83d : 0x9a7ad8, opacity: 1 - p)
            }
        }
        Pixels.mascot(ctx, x: width / 2 - 50 + x, ground: ground - up - swoop - hover, tilt: s > 0.7 && s < 2.7 ? -8 : loop + sin(t * 1.6) * 2, flying: true, happy: s < 4.2, blink: Pixels.blink(t)) { m in
            // Under Baobao's mouth, which is lower than a pixel mascot's face.
            let y: CGFloat = Pixels.flat ? 143 : 128, sway = s > 0.7 && s < 2.7 ? 2 : CGFloat(sin(t * 2)) * 1.2
            Pixels.box(m, -8, y, 176, 8, 0x9a5a2a)
            Pixels.box(m, 160, y - 6, 8, 20, 0xd8433a)
            if Pixels.flat {
                Flat.bristles(m, x: 166, y: y + 4)
                Pixels.cells(m, hat[...], x: 35, y: 12, cell: 5, flat: Flat.witchHat(sway: sway))
                return
            }
            for (i, w) in [30, 42, 46, 40, 28].enumerated() { Pixels.box(m, 168, y - 12 + CGFloat(i) * 6.4, CGFloat(w), 6.6, i % 2 == 0 ? 0xffc83d : 0xd99a1e) }
            // The hat's tip nods.
            Pixels.cells(m, hat[4...], x: 35, y: 41, cell: 5)
            Pixels.cells(m, hat[2..<4], x: 35 + (sway * 0.5).rounded() * 5, y: 31, cell: 5)
            Pixels.cells(m, hat[..<2], x: 35 + sway.rounded() * 5, y: 21, cell: 5)
        }
    }

    private static func roll(_ ctx: GraphicsContext, width: CGFloat, ground: CGFloat, t: Double, since s: Double) {
        // It tips over and rolls to one side, bumps, rolls to the other, and comes back dizzy.
        let far = min(Double(width) / 2 - 50, 150)
        let x = Pixels.key(s, [(0.7, 0), (1.5, -far), (1.7, -far + 8), (2.9, far), (3.1, far - 8), (3.9, 0)])
        let hop = Pixels.key(s, [(1.5, 0), (1.6, 12), (1.75, 0), (2.9, 0), (3, 12), (3.15, 0)])
        let rolling = s > 0.7 && s < 3.9
        Pixels.mascot(ctx, x: width / 2 - 50 + x, ground: ground - hop, rise: rolling ? 0 : Pixels.key(s, [(0, 0), (0.4, -1.2), (0.6, 0.4), (0.7, 0)]),
                      // As far round as it has rolled: a whole number of turns from home and back.
                      tilt: rolling ? Double(x) / far * 360 : sin(t * 2.6) * (s < 5.4 ? 9 : 4), flying: rolling, waving: !rolling && s < 6, happy: !rolling, blink: rolling || Pixels.blink(t)) { m in
            Pixels.cells(m, shell[...], x: 20, y: Pixels.flat ? 128 : 121, cell: 10, flat: Flat.shell)
            Pixels.cells(m, lid[...], x: 60, y: Pixels.flat ? 33 : 41, cell: 5, flat: Flat.lid)
        }
    }

    private static func vampire(_ ctx: GraphicsContext, mid: CGFloat, ground: CGFloat, t: Double, since s: Double) {
        // Gone in a cloud of bats, which wheel about and come together again.
        let apart = Pixels.key(s, [(0.9, 0), (1.5, 1), (2.6, 1), (3.2, 0)]), whole = s < 0.95 || s > 3.1
        if !whole {
            for i in 0..<9 {
                let a = Double(i) * 0.698 + s * 2.2
                bat(ctx, x: mid - 10 + CGFloat(cos(a)) * (36 + CGFloat(i * 23 % 90)) * apart, y: ground - 50 + CGFloat(sin(a * 1.3)) * 44 * apart, t: s + Double(i) * 0.07)
            }
            return
        }
        let flap = CGFloat(sin(t * 2.4)) * 5, spread = Pixels.key(s, [(3.1, 1), (3.4, 1), (3.9, 0)]) * (s < 90 && s > 3 ? 1 : 0)
        // The cape, behind: it flares as he turns up again.
        if Pixels.flat { Flat.cape(ctx, x: mid, ground: ground, hem: 46 + spread * 34 + flap * 0.4, blow: flap * 0.6) } else {
            for i in 0..<9 {
                let w = 34 + CGFloat(i) * (2 + spread * 4), y = ground - 54 + CGFloat(i) * 6
                Pixels.box(ctx, mid - w - flap * CGFloat(i) / 16, y, w * 2, 6.3, 0x432a73); Pixels.box(ctx, mid - w + 5 - flap * CGFloat(i) / 16, y, w * 2 - 10, 6.3, 0xa82a24)
            }
        }
        Pixels.mascot(ctx, x: mid - 50, ground: ground, rise: Pixels.key(s, [(3.1, -1), (3.35, 1), (3.7, 0)]) + CGFloat(abs(sin(t * 1.2))) * 0.2, waving: s > 3.2 && s < 4.6, blink: Pixels.blink(t)) { m in
            // Slicked hair to a point, and fangs.
            if Pixels.flat { return Flat.vampire(m) }
            let hair = [(64, 96), (40, 121), (40, 121), (40, 30), (131, 30), (88, 25), (94, 13)]
            for (i, (x, w)) in hair.enumerated() { Pixels.box(m, CGFloat(x), 58 + CGFloat([0, 1, 2, 3, 3, 3, 4][i]) * 6, CGFloat(w), 6.4, 0x432a73) }
            for x in [CGFloat(86), 108] { Pixels.box(m, x, 119, 6, 9, 0xffffff) }
        }
    }
}
