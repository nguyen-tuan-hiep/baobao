import SwiftUI

// The events' scenes, beside Christmas's; each is a toy of its own. `t` is a clock for what never stops, and `taps` what
// the finger has done: every position is worked out from them, so nothing is stored between frames.

/// 春节: a lion dance under a string of lanterns. A tap throws a red envelope there; the lion leaps for it, and out come
/// coins and a New Year word.
enum LunarNewYear {
    private static let lion = Pixels.mirrored([
        "............y", "...........yg", ".ww....rrrryg", "wyyw.rrrrrrry", "wyywrrwwwrrrr", ".wwrrwwkwwrrr",
        "..rrrwwkwwrry", "..rrrrwwwrryy", ".wrrrrrrrrryy", "wwwwyyyyyyyyy", "wwwwwwwwwwwww", ".ww.ww.ww.ww.",
    ])
    private static let envelope = ["rrrrrrr", "RrrrrrR", "rRrrrRr", "rrRyRrr", "rrryrrr", "rrrrrrr", "rrrrrrr", "rrrrrrr"]
    private static let words = ["福", "春", "财", "喜", "乐", "吉"]
    /// How long a leap takes.
    private static let leap = 0.8

    /// Where the lion's head was `delay` seconds ago: its middle, how high, how far through a leap (1 is landed), and which
    /// way it faces (-1 left to 1 right, passing through 0 as it turns). The body follows on the head's own path, late.
    private static func pose(_ taps: Taps, home: CGFloat, width: CGFloat, delay: Double) -> (x: CGFloat, up: CGFloat, p: Double, face: CGFloat) {
        var x = home, up: CGFloat = 0, p = 1.0, face: CGFloat = -1
        for (i, tap) in taps.recent.enumerated() {
            let ago = tap.ago - delay
            guard ago > 0 else { break }
            let next = i + 1 < taps.recent.count ? taps.recent[i + 1].ago - delay : 0
            let spent = ago - max(0, next), target = min(width - 40, max(40, tap.at.x)), way: CGFloat = target < x ? -1 : 1
            p = min(1, spent / leap)
            face += (way - face) * Pixels.key(spent, [(0, 0), (0.25, 1)])
            x += (target - x) * Pixels.key(p, [(0.1, 0), (0.9, 1)])
            up = CGFloat(sin(.pi * min(1, max(0, (p - 0.1) / 0.8)))) * 44
        }
        return (x, up, p, face)
    }

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 12, home = size.width / 2 - 28

        // Lanterns on a rope from edge to edge.
        let gaps = max(2, Int(size.width / 74)), gap = size.width / CGFloat(gaps)
        for i in 0..<gaps {
            let left = CGFloat(i) * gap
            var rope = Path(); rope.move(to: CGPoint(x: left, y: 4)); rope.addQuadCurve(to: CGPoint(x: left + gap, y: 4), control: CGPoint(x: left + gap / 2, y: 22))
            ctx.stroke(rope, with: .color(Color(hex: 0xd99a1e)), lineWidth: 2)
            var l = ctx
            l.translateBy(x: left + gap / 2, y: 13); l.rotate(by: .degrees(sin(t * 1.6 + Double(i)) * 7))
            Pixels.cells(l, MidAutumn.lantern[...], x: -12, y: 0, cell: 3)
        }

        // The body: close slices of red cloth, gold and fur on trotting feet, from the tail to the neck.
        let head = pose(taps, home: home, width: size.width, delay: 0), trot = t * 7, slices = 16
        for i in (1...slices).reversed() {
            let k = Double(i) / Double(slices), late = pose(taps, home: home, width: size.width, delay: k * 0.3)
            let h = 34 - CGFloat(k) * 10, x = late.x - late.face * (20 + CGFloat(k) * 62), wave = CGFloat(sin(trot - k * 5)) * 2.5
            let foot = ground - late.up, top = foot - h - 5 - wave
            if i == slices {
                let wag = CGFloat(sin(t * 9)) * 3
                Pixels.box(ctx, x - 3, top + 4, 8, 8, 0xd8433a); Pixels.box(ctx, x - 5 - late.face * 5, top - 4 + wag, 10, 9, 0xffc83d); Pixels.box(ctx, x - 3 - late.face * 9, top - 9 + wag, 7, 7, 0xeaf4fb)
                continue
            }
            if i % 4 == 2 {
                for dx in [CGFloat(-6), 3] { Pixels.box(ctx, x + dx, top + h - 4, 5, foot - top - h + 4 - max(0, CGFloat(sin(trot + Double(i) + Double(dx)))) * 3, 0xffc83d) }
            }
            // Wide enough to overlap when a leap stretches it.
            Pixels.box(ctx, x - 8, top, 16, h - 4, i / 2 % 2 == 0 ? 0xd8433a : 0xc23a32)
            Pixels.box(ctx, x - 8, top + 7, 16, 4, 0xffc83d)
            Pixels.box(ctx, x - 8, top - 3, 16, 4, 0xeaf4fb)
            for n in 0..<4 { Pixels.box(ctx, x - 8 + CGFloat(n) * 4, top + h - 4, 4, n % 2 == 0 ? 5 : 3, 0xeaf4fb) }
        }

        let landing = head.p >= 1 ? taps.ago - leap : -1
        let squash = head.p < 0.1 ? -1 : head.p < 1 ? 0.7 : Pixels.key(landing, [(0, -1.6), (0.25, 0.5), (0.45, 0)])
        Pixels.mascot(ctx, x: head.x - 50, ground: ground - head.up, rise: squash + CGFloat(abs(sin(trot / 2))) * 0.35,
                      tilt: head.p < 1 ? Double(head.face) * -10 : sin(t * 3) * 4 + (landing > 0 && landing < 1 ? sin(landing * 26) * 9 * (1 - landing) : 0),
                      happy: taps.ago < 2.2, blink: Pixels.blink(t)) { m in
            Pixels.cells(m, lion[...], x: 35, y: 30, cell: 5)
        }

        // Each envelope waits where it was thrown until the lion has it.
        for (i, tap) in taps.recent.enumerated() where tap.ago < 3 {
            let at = CGPoint(x: min(size.width - 40, max(40, tap.at.x)), y: min(ground - 40, max(36, tap.at.y))), caught = leap * 0.6
            if tap.ago < caught {
                let pop = Pixels.key(tap.ago, [(0, 0.2), (0.14, 1.25), (0.24, 1)])
                var e = ctx
                e.translateBy(x: at.x, y: at.y); e.scaleBy(x: pop, y: pop); e.rotate(by: .degrees(sin(tap.ago * 18) * 9))
                Pixels.cells(e, envelope[...], x: -12, y: -14, cell: 3.5)
            } else {
                let q = tap.ago - caught
                for k in 0..<9 where q < 1.3 {
                    let a = Double(k) * 0.7 + Double(i), y = at.y + CGFloat(-abs(sin(a)) * 70 * q - 20 * q + 150 * q * q)
                    // A coin turns as it falls.
                    let w = 7 * abs(cos(q * 9 + a))
                    if y < ground { Pixels.box(ctx, at.x + CGFloat(cos(a) * 62 * q) - w / 2, y, max(2, w), 7, k % 3 == 0 ? 0xd99a1e : 0xffc83d) }
                }
                let number = taps.count - taps.recent.count + i, grow = Pixels.key(q, [(0, 0.3), (0.2, 1.2), (0.35, 1)])
                var c = ctx; c.opacity = Double(Pixels.key(q, [(1.4, 1), (2.1, 0)]))
                Pixels.han(c, words[number % words.count], x: at.x, y: max(20, at.y - 12 - CGFloat(q) * 16), size: 30 * grow, 0xd8433a)
            }
        }
    }
}

/// 端午节: a dragon boat race down a river, against a crew of zongzi. Each tap is a hard stroke; stop, and they pull ahead.
enum DragonBoat {
    private static let zongzi = Pixels.mirrored(["....g", "...gg", "...gG", "..ggg", "..ccc", ".gggg", ".gegg", "ggggg"])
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
            Pixels.cells(far, zongzi[...], x: CGFloat(i) * 44 - 62, y: -52 - hop - dip)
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
        for (i, (inset, hex)) in [(CGFloat(0), UInt32(0xffc83d)), (2, paint), (5, paint), (12, dark)].enumerated() {
            Pixels.box(ctx, x - 74 + inset, deck + CGFloat(i) * 5, 148 - inset * 2, 5.3, hex)
        }
        for i in 0..<9 { Pixels.box(ctx, x - 62 + CGFloat(i) * 15, deck + 7, 5, 5, 0xffc83d) }
        Pixels.cells(ctx, head[...], x: x - 104, y: deck - 32)
        Pixels.cells(ctx, tail[...], x: x + 66, y: deck - 15)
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
            c.drawLayer { Pixels.cells($0, sky[...], x: size.width * (0.06 + 0.27 * CGFloat(i)) + CGFloat(sin(t * 0.5 + Double(i))) * 5, y: size.height * CGFloat(1 - p) - 20, cell: 1.6) }
        }

        // The rabbit pounds rice in its mortar on one cloud; mooncakes wait on the other.
        let drift = CGFloat(sin(t * 0.7)) * 4, beat = abs(sin(t * 3.2))
        let left = mid - side - 26 + drift, right = mid + side - 26 - drift
        Pixels.cells(ctx, cloud[...], x: left, y: 96)
        Pixels.cells(ctx, rabbit[...], x: left + 4, y: 72 + CGFloat(beat) * 2, cell: 3.4)
        Pixels.box(ctx, left + 36, 88, 16, 12, 0x9a5a2a); Pixels.box(ctx, left + 34, 86, 20, 4, 0xb87440)
        Pixels.box(ctx, left + 42, 64 + CGFloat(beat) * 10, 4, 20, 0x6b3a1c); Pixels.box(ctx, left + 28, 80 + CGFloat(beat) * 5, 15, 4, 0xeaf4fb)
        Pixels.cells(ctx, cloud[...], x: right, y: 82)
        for i in 0..<2 { Pixels.cells(ctx, cake[...], x: right + 12, y: 69 - CGFloat(i) * 13, cell: 2.8) }

        // The crescent, a cradle hung from above the picture. A tap sets it swinging harder.
        let swing = sin(t * 1.5) * (4 + 9 * exp(-min(taps.ago, 20) * 0.7))
        var m = ctx
        m.translateBy(x: mid, y: -40); m.rotate(by: .degrees(swing)); m.translateBy(x: 0, y: 124)
        m.fill(Path(ellipseIn: CGRect(x: -74, y: -64, width: 148, height: 134)), with: .color(Color(hex: 0xffd76a).opacity(0.14)))
        // Sitting down in it, feet out of sight; it leans against the swing to keep its seat.
        Pixels.mascot(m, x: -45, ground: PixelMascot.on ? 35 : 32, tilt: -swing * 0.7, hand: taps.ago < 1.3 ? CGPoint(x: 4, y: 62 + sin(t * 12) * 8) : nil, waving: taps.ago < 1.3, happy: taps.ago < 2.5, blink: Pixels.blink(t))
        for j in -14...14 {
            for i in -14...14 {
                let x = Double(i) * 4, y = Double(j) * 4
                guard x * x + y * y <= 57 * 57, (x - 5) * (x - 5) + (y + 27) * (y + 27) > 51 * 51 else { continue }
                Pixels.box(m, CGFloat(x), CGFloat(y), 4.3, 4.3, x * x + y * y > 51 * 51 && y > x ? 0xf5cf63 : 0xffe08a)
            }
        }
        for (x, y) in [(-34, 30), (-6, 42), (24, 34)] { Pixels.box(m, CGFloat(x), CGFloat(y), 8, 5, 0xf0c553) }

        for (i, tap) in taps.recent.enumerated() where tap.ago < 8 {
            let q = tap.ago, pop = Pixels.key(q, [(0, 0.2), (0.2, 1.15), (0.35, 1)]), number = taps.count - taps.recent.count + i
            let x = tap.at.x + CGFloat(sin(q * 1.6)) * 7, y = tap.at.y - CGFloat(max(0, q - 0.3)) * 24
            var c = ctx; c.opacity = min(1, max(0, Double(y + 100) / 60)) * Double(Pixels.key(q, [(7, 1), (8, 0)]))
            c.translateBy(x: x, y: y); c.scaleBy(x: pop, y: pop); c.rotate(by: .degrees(sin(q * 1.6) * 5))
            c.drawLayer { l in
                l.fill(Path(ellipseIn: CGRect(x: -30, y: -28, width: 60, height: 60)), with: .color(Color(hex: 0xffb52e).opacity(0.18 + 0.05 * sin(t * 7))))
                Pixels.cells(l, sky[...], x: -16, y: -16)
                Pixels.han(l, words[number % words.count], x: 0, y: -2, size: 18, 0xa82a24)
            }
        }
    }
}

/// 万圣节: a dressing-up box. Each tap goes off in a puff of smoke, and the mascot comes out as something else: a witch
/// who flies off and back, a pumpkin that rolls, a ghost that fades, a vampire who scatters into bats.
enum Halloween {
    private static let pumpkin = Pixels.mirrored(["......g", ".....gG", "..oooOo", ".oooOoo", "oooOooo", "ooyOooo", "oyyyooy", "oooOooo", "oyyyyyy", "ooyyOyy", ".oooOoo", "..oooOo"])
    private static let tomb = Pixels.mirrored(["..ttt", ".tttt", "ttttt", "ttTTT", "ttttt", "ttTTT", "ttttt", "ttttt", "ttttt"])
    private static let hat = Pixels.mirrored([
        "............p", "...........pp", "...........pp", "..........ppp", ".........pppp", ".........pppp", "........ppppp", ".......pppppp", ".......oooooo", "ppppppppppppp", ".PPPPPPPPPPPP",
    ])
    private static let bats = [["p.....p", "pp.p.pp", ".ppppp.", "..ppp.."], ["..p.p..", ".ppppp.", "ppppppp", "p.....p"]]
    /// A sheet in 10-unit cells, with two holes the mascot looks out of.
    private static let sheet = Pixels.mirrored([".....www", "...wwwww", "..wwwwww", ".swwwwww", ".swwwwww", "swww...w", "swww...w", "swww...w", "swwwwwww", "swwwwwww", "swwwwwww", "swwwwwww"])
    private static let shell = Pixels.mirrored(["oO..Oo..", "oOooOooo", ".OooOooo", "..ooOooo"])
    private static let lid = Pixels.mirrored([".......g", ".......G", "....ooOo", "..ooOooo"])

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let ground = size.height - 12, mid = size.width / 2
        // The graveyard: a moon, stones and lit pumpkins to either side.
        Pixels.ball(ctx, x: mid + 66, y: 38, r: 27, lit: 0xffe9a8, shade: 0xffe08a)
        for (dx, stone) in [(-170.0, true), (-124, false), (-76, true), (78, false), (128, true), (172, false)] as [(CGFloat, Bool)] where abs(dx) < mid + 10 {
            if stone { Pixels.cells(ctx, tomb[...], x: mid + dx - 15, y: ground - 27, cell: 3) } else {
                let glow = 0.16 + 0.06 * sin(t * 8 + dx) * sin(t * 5)
                ctx.fill(Path(ellipseIn: CGRect(x: mid + dx - 27, y: ground - 40, width: 54, height: 50)), with: .color(Color(hex: 0xffb52e).opacity(glow)))
                Pixels.cells(ctx, pumpkin[...], x: mid + dx - 17, y: ground - 29, cell: 2.4)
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
        ctx.drawLayer { Pixels.cells($0, bats[Int(t * 8) % 2][...], x: x, y: y, cell: 3) }
    }

    private static func ghost(_ ctx: GraphicsContext, mid: CGFloat, ground: CGFloat, t: Double, since s: Double) {
        // It drifts about, thin air for a moment and then BOO, big and close.
        let boo = Pixels.key(s, [(0.9, 0), (1.5, 0), (1.62, 1), (2.1, 1), (2.4, 0)])
        var c = ctx
        c.opacity = Double(Pixels.key(s, [(0.6, 1), (1, 0.12), (1.5, 0.12), (1.6, 1)]))
        c.translateBy(x: mid + CGFloat(sin(t * 0.9)) * 22 * (1 - boo), y: ground - 6 - CGFloat(sin(t * 1.8)) * 5); c.scaleBy(x: 1 + boo * 0.35, y: 1 + boo * 0.35)
        c.drawLayer { l in
            Pixels.mascot(l, x: -50, ground: -6, tilt: sin(t * 1.3) * 5, flying: true, happy: s > 1.5 && s < 2.8, blink: Pixels.blink(t)) { m in
                Pixels.cells(m, sheet[...], x: 20, y: PixelMascot.on ? 40 : 35, cell: 10)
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
            // Under Baobao's mouth, which is lower than Fangfang's face.
            let y: CGFloat = PixelMascot.on ? 128 : 143, sway = s > 0.7 && s < 2.7 ? 2 : CGFloat(sin(t * 2)) * 1.2
            Pixels.box(m, -8, y, 176, 8, 0x9a5a2a)
            Pixels.box(m, 160, y - 6, 8, 20, 0xd8433a)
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
            Pixels.cells(m, shell[...], x: 20, y: PixelMascot.on ? 121 : 126, cell: 10)
            Pixels.cells(m, lid[...], x: 60, y: 41, cell: 5)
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
        for i in 0..<9 {
            let w = 34 + CGFloat(i) * (2 + spread * 4), y = ground - 54 + CGFloat(i) * 6
            Pixels.box(ctx, mid - w - flap * CGFloat(i) / 16, y, w * 2, 6.3, 0x432a73); Pixels.box(ctx, mid - w + 5 - flap * CGFloat(i) / 16, y, w * 2 - 10, 6.3, 0xa82a24)
        }
        Pixels.mascot(ctx, x: mid - 50, ground: ground, rise: Pixels.key(s, [(3.1, -1), (3.35, 1), (3.7, 0)]) + CGFloat(abs(sin(t * 1.2))) * 0.2, waving: s > 3.2 && s < 4.6, blink: Pixels.blink(t)) { m in
            // Slicked hair to a point, narrower on Baobao's round head; and fangs.
            let hair = PixelMascot.on ? [(64, 96), (40, 121), (40, 121), (40, 30), (131, 30), (88, 25), (94, 13)] : [(74, 54), (62, 78), (54, 94), (50, 26), (126, 26), (88, 25), (94, 13)]
            for (i, (x, w)) in hair.enumerated() { Pixels.box(m, CGFloat(x), (PixelMascot.on ? 58 : 46) + CGFloat([0, 1, 2, 3, 3, 3, 4][i]) * 6, CGFloat(w), 6.4, 0x432a73) }
            for x in [CGFloat(86), 108] { Pixels.box(m, x, 119, 6, 9, 0xffffff) }
        }
    }
}
