import SwiftUI

// The four seasons' scenes, for when there is no festival. Like the festivals', each is worked out from the clock `t` and
// the `taps`; they may draw above their frame, up to `EventScene.headroom`.

/// 春: a swallow kite on its string. It swoops to wherever is tapped, and a flower comes up below.
enum Spring {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Spring", note: "春天 · Fly a kite",
        label: { _ in ("Mascot flying a kite", "Sends the kite there and plants a flower") },
        rest: { _ in 0.3 }, fall: .init(count: 30, size: CGSize(width: 6, height: 4), colors: [0xff9dbb, 0xffc4d6]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.spring)

    private static let kite = Pixels.mirrored(["......rr", "......we", "rr...rrr", "yrrrrrry", ".yyrrryy", "...yrrry", ".....rry", "....rrr.", "...rr...", "..rr...."])
    private static let petals: [UInt32] = [0xff8fb1, 0xffc83d, 0x9a7ad8, 0xff7a6b, 0x7cc4ff]

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 10, mid = size.width / 2, me = max(48, mid - 104)

        // A cherry tree in flower, leaning in from the right.
        let tree = size.width - max(34, size.width * 0.1), sway = CGFloat(sin(t * 0.8)) * 2
        if Pixels.flat {
            var trunk = ctx
            trunk.translateBy(x: tree, y: ground)
            trunk.shape("M-9 1Q-3 -20 -7 -46L-20 -64L-14 -67L-3 -54L6 -72L12 -69L4 -46Q3 -20 9 1Z", 0x8a5a38)
        } else {
            for i in 0..<8 { Pixels.box(ctx, tree - 5 + CGFloat(i / 3) * -2, ground - CGFloat(i + 1) * 8, 11 - CGFloat(i / 3), 8.4, i % 3 == 1 ? 0x7a4a2c : 0x8a5a38) }
        }
        for (x, y, r) in [(-32, -76, 17), (24, -80, 19), (-4, -66, 17), (-20, -96, 20), (12, -104, 21)] as [(CGFloat, CGFloat, CGFloat)] {
            Pixels.ball(ctx, x: tree + x + sway * (-y / 80), y: ground + y, r: r, lit: 0xffc4d6, shade: 0xf79bb8)
        }
        for i in 0..<9 { Pixels.box(ctx, tree - 42 + CGFloat(i * 29 % 78) + sway, ground - 62 - CGFloat(i * 17 % 52), 4, 4, 0xffe4ec) }

        // Grass, and what has been planted in it.
        if Pixels.flat { Flat.strip(ctx, to: size.width, bottom: ground + 9, 0x7cc46a) { ground + 1 - sin($0 * 0.03) * 1.5 } } else { Pixels.box(ctx, 0, ground, size.width, 5, 0x7cc46a) }
        for i in 0..<Int(size.width / 13) {
            let h = CGFloat(4 + i * 7 % 6)
            if Pixels.flat {
                let x = CGFloat(i * 13 + i * i % 5), tip = x + CGFloat(sin(t * 1.5 + Double(i))) * 2 + CGFloat(i % 3 - 1) * 3
                ctx.fill(Path { p in
                    p.move(to: CGPoint(x: x - 2, y: ground + 2)); p.addQuadCurve(to: CGPoint(x: tip, y: ground - h - 3), control: CGPoint(x: x - 1.5, y: ground - h * 0.6))
                    p.addQuadCurve(to: CGPoint(x: x + 2, y: ground + 2), control: CGPoint(x: x + 1.5, y: ground - h * 0.4)); p.closeSubpath()
                }, with: .color(Color(hex: i % 3 == 0 ? 0x5aa84e : 0x7cc46a)))
                continue
            }
            Pixels.box(ctx, CGFloat(i * 13 + i * i % 5) + CGFloat(sin(t * 1.5 + Double(i))) * 1.2, ground - h, 3, h, i % 3 == 0 ? 0x5aa84e : 0x7cc46a)
        }
        for i in 0..<5 { flower(ctx, x: size.width * (0.08 + 0.19 * CGFloat(i)), ground: ground, h: 9, t: t + Double(i), petals[i], grown: 1) }
        for (i, tap) in taps.recent.enumerated() {
            let n = taps.count - taps.recent.count + i
            flower(ctx, x: tap.at.x, ground: ground, h: CGFloat(18 + n * 7 % 14), t: t + Double(n), petals[n % petals.count], grown: Pixels.key(tap.ago, [(0.5, 0), (1, 1.2), (1.2, 1)]))
        }

        // The kite goes from tap to tap, with a turn on the way, and never hangs still.
        var at = CGPoint(x: mid + 26, y: 8), speed: CGFloat = 0
        for (i, tap) in taps.recent.enumerated() {
            let spent = tap.ago - (i + 1 < taps.recent.count ? taps.recent[i + 1].ago : 0), p = Pixels.key(spent, [(0, 0), (1.1, 1)])
            let to = CGPoint(x: min(size.width - 34, max(34, tap.at.x)), y: min(ground - 64, tap.at.y - 26))
            let turn = spent < 1.1 ? Double(p) * 2 * .pi : 0
            speed = spent < 1.1 ? (to.x - at.x) * 4 * p * (1 - p) / 90 : 0
            at = CGPoint(x: at.x + (to.x - at.x) * p + CGFloat(sin(turn)) * 20, y: at.y + (to.y - at.y) * p - CGFloat(1 - cos(turn)) * 12)
        }
        at.x += CGFloat(sin(t * 0.7)) * 12; at.y += CGFloat(sin(t * 1.3)) * 6

        let tug = taps.ago < 1.1 ? CGFloat(sin(taps.ago * 9)) * 0.5 : 0
        let hand = CGPoint(x: 10, y: 74 + sin(t * 2) * 6), grip = !Pixels.flat ? CGPoint(x: me + 50 - hand.x / 2, y: ground - 80 + hand.y / 2) : CGPoint(x: me + 39, y: ground - 24)
        var string = Path(); string.move(to: grip)
        string.addQuadCurve(to: CGPoint(x: at.x, y: at.y + 6), control: CGPoint(x: (grip.x + at.x) / 2, y: max(grip.y, at.y) - 4 + CGFloat(sin(t * 1.6)) * 4))
        ctx.stroke(string, with: .color(Color(hex: 0x9aa3b2)), lineWidth: 1.5)

        let tilt = sin(t * 1.1) * 7 + Double(speed) * 26
        for side in [CGFloat(-1), 1] {
            for k in 0..<11 {
                let d = CGFloat(k)
                Pixels.box(ctx, at.x + side * (12 - d * 0.4) + CGFloat(sin(t * 6 - Double(k) * 0.6)) * (1 + d * 0.7) - speed * d * 4 - CGFloat(tilt) * 0.25, at.y + 16 + d * 4.5, 4, 5, k % 2 == 0 ? 0xffc83d : 0xd8433a)
            }
        }
        var k = ctx
        k.translateBy(x: at.x, y: at.y); k.rotate(by: .degrees(tilt))
        Pixels.cells(k, kite[...], x: -28, y: -17, cell: 3.5, flat: Flat.kite)

        // Mirrored, so its hand is on the kite's side.
        Pixels.mascot(ctx, x: me - 50, ground: ground, rise: tug, lean: tug, turn: -1, tilt: -3, hand: hand, happy: taps.ago < 1.8, blink: Pixels.blink(t))
    }

    private static func flower(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, h: CGFloat, t: Double, _ hex: UInt32, grown: CGFloat) {
        guard grown > 0 else { return }
        let top = ground - h * grown, nod = CGFloat(sin(t * 1.4)) * 1.5, s = 4 * min(1, grown) * (h > 12 ? 1 : 0.75)
        Pixels.box(ctx, x - 1, top, 2.5, ground - top, 0x5aa84e)
        if Pixels.flat { return Flat.blossom(ctx, x + nod, top, s * 1.75, hex) }
        for (dx, dy) in [(-1, 0), (1, 0), (0, -1), (0, 1)] as [(CGFloat, CGFloat)] { Pixels.box(ctx, x + nod + dx * s - s / 2, top + dy * s - s / 2, s + 0.3, s + 0.3, hex) }
        Pixels.box(ctx, x + nod - s / 2, top - s / 2, s, s, 0xfff2b8)
    }
}

/// 夏: afloat in a swimming ring, in sunglasses. A tap sends the mascot flying out of the water for a trick and a splash.
enum Summer {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Summer", note: "夏天 · Tricks in the sea",
        label: { _ in ("Mascot in a swimming ring", "Does a trick out of the water") },
        rest: { _ in 1.3 }, fall: .init(count: 16, size: CGSize(width: 5, height: 5), colors: [0x7cc4ff, 0x9ad4f7], round: true, up: true),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.summer)

    private static let fish = ["...oo.....", "o.oooooo..", "oooyoooeo.", "oooyoooooo", "o.ooooooo.", "...oo....."]
    static let cloud = ["....wwww......", "..wwwwwwww.ww.", ".wwwwwwwwwwwww", ".ssssssssssss."]
    /// When it leaves the water, and when it's back.
    private static let up = 0.2, down = 1.25

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let sea = size.height - 40, mid = size.width / 2, s = taps.ago

        // The sun, its rays turning.
        let sun = CGPoint(x: size.width - 56, y: 26)
        for i in 0..<10 {
            var r = ctx
            r.translateBy(x: sun.x + 2, y: sun.y + 2); r.rotate(by: .degrees(Double(i) * 36 + t * 12))
            Pixels.box(r, -2.5, -34 - CGFloat(sin(t * 3 + Double(i))) * 2, 5, 9, 0xffc83d)
        }
        Pixels.ball(ctx, x: sun.x, y: sun.y, r: 19, lit: 0xffd95a, shade: 0xffc83d)
        for (x, y, v) in [(0.12, 12.0, 5.0), (0.55, -14, 8)] {
            let span = Double(size.width) + 80
            Pixels.cells(ctx, cloud[...], x: CGFloat((Double(size.width) * x + t * v).truncatingRemainder(dividingBy: span)) - 60, y: CGFloat(y), cell: 3.4, flat: Flat.cloud)
        }

        // A sandbank with a palm.
        let palm = max(26, mid - 142)
        if Pixels.flat {
            ctx.oval(palm, sea + 2, 46, 17, 0xeccb7a); ctx.oval(palm - 4, sea, 36, 13, 0xf6dd9a)
            for (hex, width) in [(UInt32(0x84582e), CGFloat(9)), (0x9a6a3a, 5)] {
                ctx.stroke(Path { $0.move(to: CGPoint(x: palm + 3, y: sea - 12)); $0.addQuadCurve(to: CGPoint(x: palm + 20, y: sea - 68), control: CGPoint(x: palm + 5, y: sea - 46)) }, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: width, lineCap: .round))
            }
        } else {
            for i in 0..<5 { Pixels.box(ctx, palm - 40 + CGFloat(i * i) * 1.6, sea - 2 - CGFloat(i) * 3, 80 - CGFloat(i * i) * 3.2, 3.4, i > 2 ? 0xf6dd9a : 0xeccb7a) }
            for i in 0..<9 { Pixels.box(ctx, palm + CGFloat(i * i) * 0.22, sea - 14 - CGFloat(i + 1) * 6, 7, 6.4, i % 2 == 0 ? 0x9a6a3a : 0x84582e) }
        }
        let crown = CGPoint(x: palm + 20, y: sea - 68)
        let fronds = Pixels.flat ? [-3.0, -0.12, -2.5, -0.65, -1.95, -1.2] : [-2.95, -2.3, -1.4, -0.7, -0.1]
        for (k, a) in fronds.enumerated() {
            if Pixels.flat {
                let spine = (0...8).map { i in
                    let d = Double(i), bend = d * d * 0.42 + sin(t * 1.3 + Double(k)) * d * 0.25
                    return CGPoint(x: crown.x + CGFloat(cos(a) * d * 4.6), y: crown.y + 2 + CGFloat(sin(a) * d * 3.2 + bend))
                }
                ctx.fill(Flat.blade(spine, 12), with: .color(Color(hex: k % 2 == 0 ? 0x4f9a4a : 0x6bb85e)))
                continue
            }
            for i in 1...8 {
                let d = Double(i), bend = d * d * 0.42 + sin(t * 1.3 + Double(k)) * d * 0.25
                Pixels.box(ctx, crown.x + CGFloat(cos(a) * d * 4.4) - 3, crown.y + CGFloat(sin(a) * d * 3.2 + bend), 6, 5, i % 2 == 0 ? 0x4f9a4a : 0x6bb85e)
            }
        }
        for dx in [CGFloat(-5), 3] { Pixels.box(ctx, crown.x + dx, crown.y + 3, 6, 6, 0x7a4a2c) }

        // A fish leaps by now and then, in its own time.
        let q = t.truncatingRemainder(dividingBy: 5.5) / 1.3
        if q < 1 {
            var f = ctx
            f.clip(to: Path(CGRect(x: 0, y: -100, width: size.width, height: sea + 100)))
            f.translateBy(x: mid + 88 + CGFloat(q) * 62, y: sea + 14 - CGFloat(sin(.pi * q)) * 52); f.rotate(by: .degrees(-50 + q * 100))
            Pixels.cells(f, fish[...], x: -15, y: -9, cell: 3, flat: Flat.fish)
        }

        // Down, up and over, and back in: a flip, a spin, or a flip the other way.
        let p = min(1, max(0, (s - up) / (down - up))), flying = p > 0 && p < 1, trick = taps.count % 3
        let bob = CGFloat(sin(t * 2)) * 2.5
        let y = flying ? CGFloat(sin(.pi * p)) * 100 : Pixels.key(s, [(0, 0), (up, -12), (up + 0.01, 0), (down, 0), (down + 0.15, -18), (down + 0.5, 6), (down + 0.8, 0)])
        Pixels.mascot(ctx, x: mid - 50, ground: sea + (Pixels.flat ? 6 : 14) - y - (flying ? 0 : bob), rise: flying ? 0.5 : 0, turn: flying && trick == 0 ? cos(p * 4 * .pi) : 1,
                      tilt: flying ? (trick == 0 ? 0 : trick == 1 ? -360 : 360) * p : sin(t * 1.4) * 4, flying: true, waving: s > down + 0.3 && s < down + 1.8, cool: true) { m in
            // The ring, under the arms.
            if Pixels.flat { return Flat.ring(m, top: 136) }
            let top: CGFloat = 122
            for i in 0..<8 { Pixels.box(m, 20 + CGFloat(i) * 20, top + (i == 0 || i == 7 ? 4 : 0), 20.5, i == 0 || i == 7 ? 16 : 24, i % 2 == 0 ? 0xff6b6b : 0xffffff) }
            Pixels.box(m, 26, top + 18, 148, 5, 0xd8433a, opacity: 0.35)
        }

        // A beach ball, thrown up by the wave it makes.
        let after = s - down, toss = after > 0.1 && after < 0.9 ? CGFloat(sin(.pi * (after - 0.1) / 0.8)) * 34 : 0
        var b = ctx
        b.translateBy(x: mid + 78, y: sea - 6 - toss - CGFloat(sin(t * 2 + 1)) * 2); b.rotate(by: .degrees(sin(t) * 14 + Double(toss) * 6))
        if Pixels.flat { Flat.beachBall(b, r: 14) } else {
            Pixels.ball(b, x: -2, y: -2, r: 13, lit: 0xffffff, shade: 0xdfe6ee)
            Pixels.box(b, -4, -14, 8, 27, 0x1cb0f6); Pixels.box(b, -14, -4, 27, 7, 0xffc83d)
        }

        // The sea, over whatever floats in it.
        if Pixels.flat {
            Flat.strip(ctx, to: size.width, bottom: size.height, 0x9ad4f7) { sea - 2 + CGFloat(sin(Double($0) * 0.1 - t * 1.6)) * 2 }
            Flat.strip(ctx, to: size.width, bottom: size.height, 0x4aa8e0) { sea + 2 + CGFloat(sin(Double($0) * 0.1 - t * 1.6)) * 2 }
            Flat.strip(ctx, to: size.width, bottom: size.height, 0x3c97d2) { sea + 20 + CGFloat(sin(Double($0) * 0.07 - t * 1.1 + 2)) * 2.5 }
        } else { Pixels.box(ctx, 0, sea, size.width, size.height - sea, 0x4aa8e0) }
        for row in Pixels.flat ? 1..<5 : 0..<5 {
            for i in 0..<Int(size.width / 26) + 2 {
                let x = (Double(i) * 26 + Double(row) * 11 + t * (6 + Double(row) * 3)).truncatingRemainder(dividingBy: Double(Int(size.width / 26) + 2) * 26) - 26
                Pixels.box(ctx, CGFloat(x), sea + CGFloat(row) * 8 + (row == 0 ? -2 : CGFloat(i % 2) * 2), row == 0 ? 17 : 13, 3, row == 0 ? 0x9ad4f7 : 0x7cc4ff)
            }
        }
        // Rings where it goes in, and the splash itself, twice: out and in.
        for (at, high) in [(up, 34.0), (down, 78)] where s > at && s < at + 0.95 {
            let q = (s - at) / 0.95
            for i in 0..<18 {
                let side = Double(i) / 17 * 2 - 1, rise = high * (1 - side * side * 0.7) * (0.6 + Double(i * 7 % 5) * 0.12)
                let y = Double(sea) - sin(.pi * min(1, q * 1.1)) * rise
                if y < Double(sea) { Pixels.box(ctx, mid + CGFloat(side * (26 + 62 * q)) - 3, CGFloat(y), 6, 6, i % 3 == 0 ? 0xb7dcf6 : 0x7cc4ff, opacity: 1 - q * 0.4) }
            }
            for side in [CGFloat(-1), 1] { Pixels.box(ctx, mid + side * CGFloat(30 + 90 * q) - 14, sea + 6, 28, 3, 0xd6effd, opacity: 1 - q) }
        }
    }
}

/// 秋: three heaps of leaves, and the mascot in one of them. Tap a heap and it burrows across and bursts out of that one.
enum Autumn {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Autumn", note: "秋天 · Hide in the leaves",
        label: { _ in ("Mascot in a heap of leaves", "Moves it to another heap") },
        rest: { _ in 0.95 }, fall: .init(count: 24, size: CGSize(width: 8, height: 6), colors: [0xf08a24, 0xd8433a, 0xffc83d, 0xc9651a]),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.autumn)

    private static let colors: [UInt32] = [0xf08a24, 0xd8433a, 0xffc83d, 0xc9651a, 0xe9a23b, 0x9a5a2a]
    static let leaf = ["...o...", ".o.O.o.", "oooOooo", ".ooOoo.", "..oOo..", "...n..."]
    /// When it bursts out, after a tap.
    private static let burst = 0.85

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 10, mid = size.width / 2, gap = min(130, size.width / 2 - 62), s = taps.ago
        let heaps = [mid - gap, mid, mid + gap]
        func heap(_ tap: CGPoint) -> Int { heaps.indices.min { abs(heaps[$0] - tap.x) < abs(heaps[$1] - tap.x) }! }
        let here = taps.recent.last.map { heap($0.at) } ?? 1, last = taps.recent.dropLast().last.map { heap($0.at) } ?? 1

        // A tree at each edge, turning.
        for (x, flip) in [(CGFloat(8), CGFloat(1)), (size.width - 8, -1)] {
            if Pixels.flat {
                var trunk = ctx
                trunk.translateBy(x: x, y: ground); trunk.scaleBy(x: flip, y: 1)
                trunk.shape("M-11 1Q-4 -30 -6 -70L-14 -94L-7 -96L2 -78L22 -98L27 -93L8 -66Q6 -30 11 1Z", 0x855530)
            } else {
                for i in 0..<12 { Pixels.box(ctx, x - 7 + CGFloat(i / 4) * 2 * flip, ground - CGFloat(i + 1) * 8, 13 - CGFloat(i / 4) * 2, 8.4, i % 4 == 1 ? 0x6f4526 : 0x855530) }
            }
            let crown: [(CGFloat, CGFloat, CGFloat)] = [(-8, -98, 22), (26, -92, 18), (12, -118, 23), (40, -114, 15)]
            for (k, (dx, dy, r)) in crown.enumerated() {
                Pixels.ball(ctx, x: x + dx * flip + CGFloat(sin(t * 0.9 + Double(k))) * 2, y: ground + dy, r: r, lit: k % 2 == 0 ? 0xf0a030 : 0xe8842c, shade: 0xc9651a)
            }
        }
        if Pixels.flat { Flat.strip(ctx, to: size.width, bottom: ground + 9, 0xc99a5c) { ground - sin($0 * 0.03) } } else { Pixels.box(ctx, 0, ground, size.width, 4, 0xc99a5c) }

        // Ducks down, goes across under a moving bump, and up it comes.
        let out = s > burst, x = heaps[out || s > 0.25 && here == last ? here : last]
        let full: CGFloat = Pixels.flat ? 36 : 27
        let height = out ? Pixels.key(s, [(burst, -50), (burst + 0.22, Double(full) + 40), (burst + 0.5, Double(full) - 8), (burst + 0.7, Double(full))]) : Pixels.key(s, [(0, Double(full)), (0.22, -50)])
        if out || s < 0.25 {
            var c = ctx
            c.clip(to: Path(CGRect(x: x - 80, y: -100, width: 160, height: ground + 100)))
            Pixels.mascot(c, x: x - 50, ground: ground - height - CGFloat(sin(t * 2)) * 1.5, tilt: sin(t * 1.7) * 4, flying: true, waving: s < burst + 2, happy: s < burst + 2, blink: Pixels.blink(t)) { m in
                Pixels.cells(m, leaf[...], x: 88, y: Pixels.flat ? 10 : 30, cell: 6, flat: Flat.maple(0xe8842c))
            }
        } else if here != last {
            let p = Pixels.key(s, [(0.22, 0), (burst, 1)])
            mound(ctx, x: heaps[last] + (heaps[here] - heaps[last]) * p, ground: ground, wide: 24, tall: 20 + CGFloat(sin(s * 30)) * 3, seed: Int(s * 14), shake: 0)
        }
        for i in heaps.indices {
            // The one it's leaving rustles, then the one it's about to leave from.
            let stir = s < 0.4 && i == last || s > burst - 0.35 && s < burst + 0.5 && i == here ? CGFloat(sin(s * 40)) * 2.5 : 0
            let puff = i == here ? Pixels.key(s, [(burst - 0.2, 1), (burst, 0.78), (burst + 0.2, 1.12), (burst + 0.4, 1)]) : 1
            mound(ctx, x: heaps[i], ground: ground, wide: 50, tall: 42 * puff, seed: i * 31, shake: stir)
        }
        // Leaves thrown up come rocking down.
        if s > burst && s < burst + 2.4 {
            let q = s - burst
            for i in 0..<22 {
                let a = Double(i) * 0.61, fly = 1 - exp(-q * 3.2), y = Double(ground) - 40 - (30 + Double(i * 13 % 60)) * 1.5 * fly + q * q * 34
                guard y < Double(ground) else { continue }
                var l = ctx
                l.translateBy(x: heaps[here] + CGFloat(cos(a) * (24 + Double(i * 7 % 50)) * 1.5 * fly + sin(q * 4 + a) * 7), y: CGFloat(y)); l.rotate(by: .degrees(sin(q * 4 + a) * 50 + a * 60))
                if Pixels.flat { l.scaleBy(x: 0.6, y: 0.6); Flat.fallen(l, colors[i % 5]); continue }
                Pixels.box(l, -4, -3, 8, 6, colors[i % colors.count]); Pixels.box(l, 4, -1, 3, 2, 0x9a5a2a)
            }
        }
    }

    private static func mound(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, wide: CGFloat, tall: CGFloat, seed: Int, shake: CGFloat) {
        if Pixels.flat { return Flat.heap(ctx, x: x, ground: ground, wide: wide, tall: tall, seed: seed, shake: shake) }
        let rows = max(2, Int(tall / 6))
        for j in 0..<rows {
            let k = CGFloat(j) / CGFloat(rows), half = wide * (1 - k * k).squareRoot(), n = Int(half / 4)
            for i in 0..<n {
                let mix = (i * 7 + j * 13 + seed + i * j * 3) % 17
                Pixels.box(ctx, x - half + CGFloat(i) * half * 2 / CGFloat(n) + CGFloat(mix % 3) - 1 + shake * k * (j % 2 == 0 ? 1 : -1), ground - (CGFloat(j) + 1) * tall / CGFloat(rows) - CGFloat(mix % 2) * 2, 10, tall / CGFloat(rows) + 2.5, colors[mix % colors.count])
            }
        }
    }
}

/// 冬: the mascot lives in a snow globe. A tap shakes it: head over heels, a blizzard, and it settles on another view.
enum Winter {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Winter", note: "冬天 · Shake the snow globe",
        label: { _ in ("Mascot in a snow globe", "Shakes the globe") },
        rest: { _ in 0.5 }, fall: .init(count: 60, size: CGSize(width: 3, height: 3), colors: [0x9aa6b8], round: true),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.winter)

    static let pine = Pixels.mirrored([".....w", "....wg", "....gg", "...wwg", "...ggG", "..ggGg", "..wwgg", ".wgggG", ".gggGg", "wwgggg", "ggGggG", ".....n", ".....n"])
    static let house = Pixels.mirrored([".....ww", "....www", "...wwww", "..wwwww", ".wwwwww", "wwwwwww", ".nnnnnn", ".nyynnn", ".nyynRR", ".nnnnRR", ".nnnnRR"])
    private static let lamp = Pixels.mirrored(["..w", ".kk", "kyy", "kyy", "kyy", ".kk", "..k", "..k", "..k", "..k", "..k", "..k", ".kk"])

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 10, mid = size.width / 2, s = taps.ago, r: CGFloat = 66, center = CGPoint(x: mid, y: ground - 82)

        // Pines out in the snow.
        for (dx, cell) in [(-150.0, 5.0), (-104, 3.6), (106, 4), (152, 5.4)] as [(CGFloat, CGFloat)] where abs(dx) < mid + 20 {
            Pixels.cells(ctx, pine[...], x: mid + dx - 6 * cell, y: ground - 13 * cell, cell: cell, flat: Flat.pine)
        }
        if Pixels.flat { Flat.drifts(ctx, to: size.width, y: ground) } else { for i in 0..<Int(size.width / 20) + 1 { Pixels.box(ctx, CGFloat(i) * 20, ground - CGFloat(i * 5 % 3) * 2, 20.4, 10, 0xeaf4fb); Pixels.box(ctx, CGFloat(i) * 20, ground + 6, 20.4, 4, 0xb7d0ee) } }

        let rattle = exp(-s * 2.6), wild = exp(-s * 0.75)
        var g = ctx
        g.translateBy(x: mid + CGFloat(sin(s * 24) * rattle) * 12, y: ground - CGFloat(abs(sin(s * 12)) * rattle) * 14); g.rotate(by: .degrees(sin(s * 24 + 1) * rattle * 13)); g.translateBy(x: -mid, y: -ground)

        // The world inside, seen through the glass.
        let glass = Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)), floor = center.y + 38
        var w = g
        w.clip(to: glass)
        Pixels.box(w, center.x - r, center.y - r, r * 2, r * 2, 0x8cc3ee)
        Pixels.box(w, center.x - r, center.y - 12, r * 2, 60, 0xb4daf5)
        // Changed while the snow hides it.
        switch (taps.count + (s < 0.35 ? 2 : 0)) % 3 {
        case 0: Pixels.box(w, center.x - 22, floor - 50, 6, 12, 0x9a5a2a); Pixels.cells(w, house[...], x: center.x - 60, y: floor - 43, flat: Flat.house)
        case 1:
            Pixels.cells(w, pine[...], x: center.x - 60, y: floor - 63, cell: 5, flat: Flat.pine)
            for i in 0..<6 where Int(t * 2.5 + Double(i)) % 3 != 0 { Pixels.box(w, center.x - 48 + CGFloat(i * 17 % 32), floor - 46 + CGFloat(i) * 6, 5, 5, [0xffc83d, 0xd8433a, 0x4585e6][i % 3]) }
        default:
            w.fill(Path(ellipseIn: CGRect(x: center.x - 68, y: floor - 78, width: 56, height: 56)), with: .color(Color(hex: 0xffe08a).opacity(0.4 + 0.08 * sin(t * 6))))
            Pixels.cells(w, lamp[...], x: center.x - 52, y: floor - 63, cell: 5, flat: Flat.lamp)
        }
        if Pixels.flat { w.oval(center.x, floor + 28, 88, 31, 0xf4fafe) } else { for i in 0..<9 { let x = CGFloat(i) - 4; Pixels.box(w, center.x + x * 16 - 8, floor - 2 + x * x * 0.5, 16.4, 60, 0xf4fafe) } }

        // Tossed about, then on its feet and a little giddy.
        let tumble = s < 0.9, hop = CGFloat(abs(sin(s * 5.2)) * exp(-s * 1.6)) * 40
        var m = w
        m.translateBy(x: center.x + 14 + CGFloat(sin(s * 11) * exp(-s * 2)) * 18, y: floor + 6); m.scaleBy(x: 0.82, y: 0.82)
        Pixels.mascot(m, x: -50, ground: -hop, tilt: tumble ? Double(Pixels.key(s, [(0, 0), (0.9, 720)])) : sin(s * 9) * 12 * exp(-(s - 0.9) * 1.4), flying: tumble, waving: s > 2 && s < 3.6, happy: s > 1.6 && s < 4, blink: s < 1.4 || Pixels.blink(t)) { m in
            if Pixels.flat { return Flat.scarf(m) }
            let y: CGFloat = 120
            Pixels.box(m, 38, y, 125, 12, 0xd8433a)
            Pixels.box(m, 122, y + 10, 16, 22, 0xd8433a); Pixels.box(m, 122, y + 26, 16, 4, 0xffffff)
        }

        for i in 0..<70 {
            let seed = Double(i) * 1.618, fall = (t * (0.07 + Double(i % 5) * 0.018) + seed).truncatingRemainder(dividingBy: 1), whirl = s * (7 - Double(i % 4)) + seed * 4
            // A few flakes always; the rest only while it's stirred up.
            guard i < 16 || Double(i) / 70 < wild * 1.3 else { continue }
            let x = sin(seed * 9) * 58 + cos(whirl) * 34 * wild, y = -64 + fall * 116 + sin(whirl) * 38 * wild
            Pixels.box(w, center.x + CGFloat(x), center.y + CGFloat(y), i % 3 == 0 ? 4 : 3, i % 3 == 0 ? 4 : 3, 0xffffff)
        }

        g.stroke(glass, with: .color(Color(hex: 0x9cc4e4)), lineWidth: 4)
        for (x, y, h) in [(-50, -26, 18), (-45, -36, 11), (-38, -44, 7)] as [(CGFloat, CGFloat, CGFloat)] { Pixels.box(g, center.x + x, center.y + y, 5, h, 0xffffff, opacity: 0.8) }
        if Pixels.flat {
            var base = g
            base.translateBy(x: mid, y: ground)
            base.shape("M-42 -27H42Q48 -27 49 -22L56 -5Q58 1 52 1H-52Q-58 1 -56 -5L-49 -22Q-48 -27 -42 -27Z", 0x9a5a2a); base.box(-58, -6, 116, 8, 4, 0x6b3a1c)
        } else { for (i, wide) in [46, 52, 56, 56].enumerated() { Pixels.box(g, mid - CGFloat(wide), ground - 26 + CGFloat(i) * 6.5, CGFloat(wide) * 2, 7, [0x9a5a2a, 0x84492a, 0x84492a, 0x6b3a1c][i]) } }
        Pixels.box(g, mid - 15, ground - 23, 30, 20, 0xffc83d)
        Pixels.han(g, "冬", x: mid, y: ground - 13, size: 17, 0x6b3a1c)
    }
}
