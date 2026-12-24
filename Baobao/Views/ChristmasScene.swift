import SwiftUI

/// Christmas: the mascot goes skating (a glide, a jump with a spin, another glide) and stays on its skates; then it builds
/// the snowman again: snow thrown up, three balls dropping into a pile, the hat, the carrot, the buttons.
enum ChristmasScene {
    // The snowman in 4-point cells: k hat, r its band, w snow, s snow in shade, e coal, o carrot. The hat is the first five rows.
    private static let snowman = [
        "...kkkkk.....", "...kkkkk.....", "...kkkkk.....", "...rrrrr.....", ".kkkkkkkkk...",
        "...swwww.....", "..swewwew....", "..swwwwoooo..", "..swwwwww....", "...ssww......",
        "..swwwwww....", ".swwwwewww...", ".swwwwwwww...", ".swwwwewww...", "..sswwwww....",
        ".sswwwwwwww..", "sswwwwwwwwww.", "sswwwwwwwwww.", "ssswwwwwwwww.", ".sssswwwwww..",
    ]
    private static let cell = Pixels.cell

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, since: Double, skating: Bool) {
        let ground = size.height - 10, snowX = size.width / 2 - 72, home = snowX + 50
        let blink = Pixels.blink(t)
        village(ctx, size, ground: ground, t: t)
        if skating { skate(ctx, x: home - 14, ground: ground, since: since, blink: blink) } else { snow(ctx, snowX: snowX, home: home, ground: ground, since: since, blink: blink) }
    }

    /// What stands on either side: a tree with its lights and presents, and a cottage with a fire in; pines beyond, out to a wide screen's edges.
    private static func village(_ ctx: GraphicsContext, _ size: CGSize, ground: CGFloat, t: Double) {
        let mid = size.width / 2, tree = mid - 146, house = mid + 100, lights: [UInt32] = [0xffc83d, 0xd8433a, 0x4585e6, 0xff8fb1]
        for (i, far) in stride(from: CGFloat(212), to: mid + 30, by: 58).enumerated() {
            let cell: CGFloat = i % 2 == 0 ? 4.6 : 3.6
            for x in [mid - far, mid + far] { Pixels.cells(ctx, Winter.pine[...], x: x - 6 * cell, y: ground - 13 * cell, cell: cell) }
        }

        Pixels.cells(ctx, Winter.pine[...], x: tree - 39, y: ground - 84.5, cell: 6.5)
        let bulbs: [(CGFloat, CGFloat)] = [(-4, -66), (6, -56), (-14, -46), (12, -40), (-3, -36), (-22, -27), (20, -23), (4, -22), (-30, -16), (-10, -17), (30, -15)]
        for (i, (x, y)) in bulbs.enumerated() {
            Pixels.box(ctx, tree + x - 2.5, ground + y, 5, 5, lights[i % 4], opacity: sin(t * 2.4 + Double(i) * 1.9) > -0.3 ? 1 : 0.35)
        }
        let glow = 0.25 + 0.12 * sin(t * 3)
        ctx.fill(Path(ellipseIn: CGRect(x: tree - 17, y: ground - 105, width: 34, height: 34)), with: .color(Color(hex: 0xffe08a).opacity(glow)))
        Pixels.box(ctx, tree - 2.5, ground - 97, 5, 17, 0xffc83d); Pixels.box(ctx, tree - 8.5, ground - 91, 17, 5, 0xffc83d)
        for (x, w, h, paper, ribbon) in [(-44, 18, 14, 0xd8433a, 0xffc83d), (12, 14, 11, 0x4585e6, 0xeaf4fb), (-22, 13, 9, 0xffc83d, 0xd8433a)] as [(CGFloat, CGFloat, CGFloat, UInt32, UInt32)] {
            Pixels.box(ctx, tree + x, ground - h, w, h, paper)
            Pixels.box(ctx, tree + x + w / 2 - 1.5, ground - h - 3, 3, h + 3, ribbon); Pixels.box(ctx, tree + x, ground - h + 3, w, 2.5, ribbon)
        }

        // Smoke from the chimney, out of sight behind the top bar.
        for i in 0..<7 {
            let p = (t * 0.13 + Double(i) / 7).truncatingRemainder(dividingBy: 1), r = 5 + CGFloat(p) * 7
            Pixels.box(ctx, house + 56 + CGFloat(sin(p * 7 + t * 0.6)) * 7 * CGFloat(p) - r / 2, ground - 74 - CGFloat(p) * 78, r, r, 0xb7c3d2, opacity: 0.6 * (1 - p))
        }
        Pixels.box(ctx, house + 51, ground - 68, 10, 26, 0xa8604a); Pixels.box(ctx, house + 49, ground - 71, 14, 5, 0xeaf4fb)
        Pixels.cells(ctx, Winter.house[...], x: house, y: ground - 60.5, cell: 5.5)
        for i in 0..<7 { Pixels.box(ctx, house + 6 + CGFloat(i) * 10, ground - 27 + CGFloat(i % 2) * 2, 4, 4, lights[i % 4], opacity: sin(t * 3 + Double(i) * 2.1) > -0.2 ? 1 : 0.35) }

        // Snow all along, and the ice it skates on.
        for i in 0..<Int(size.width / 20) + 1 { Pixels.box(ctx, CGFloat(i) * 20, ground - (abs(CGFloat(i) * 20 + 10 - mid) < 92 ? 0 : CGFloat(i * 5 % 3) * 2), 20.4, 10, 0xeaf4fb) }
        Pixels.box(ctx, mid - 84, ground + 2, 176, 6, 0xb4daf5)
        for x in [-60, -8, 40, 62] as [CGFloat] { Pixels.box(ctx, mid + x, ground + 4, 14, 2, 0xffffff) }
    }

    // MARK: Skating

    private static func skate(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, since s: Double, blink: Bool) {
        // Crouch and push off, glide on one leg, gather, jump with a spin, land low, glide again, and stand.
        let rise = Pixels.key(s, [(0.3, 0), (0.5, -1), (0.75, 1.4), (1.7, 1.4), (1.9, 0), (2.1, -1.2), (2.25, 0), (2.8, 0), (2.9, -1.2), (3.15, -1), (3.4, 1.4), (4.4, 1.4), (4.6, 0), (4.8, -0.8), (5.1, 0)])
        let lean = Pixels.key(s, [(0.3, 0), (0.5, 0.4), (0.75, -2), (1.7, -1.6), (1.9, 0), (3.1, 0.4), (3.4, -2), (4.4, -1.6), (4.6, 0)])
        let hop = Pixels.key(s, [(2.2, 0), (2.5, 44), (2.8, 0)]), spin = Pixels.key(s, [(2.2, 0), (2.8, 2 * .pi)])
        let kick = (0.62..<1.8).contains(s) || (3.27..<4.5).contains(s)
        // Its edges as it turns: never thinner than half, a mascot has a side too.
        let turned = cos(spin), width = max(0.55, abs(turned))
        let pixel = PixelMascot.on

        // Streaks on the ice, and snow sprayed up behind each push and at the landing.
        if kick {
            for i in 0..<3 {
                let p = (s * 1.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                ctx.fill(Path(CGRect(x: x + 46 + CGFloat(p) * 50, y: ground, width: 14 - CGFloat(p) * 10, height: 2)), with: .color(Color(hex: 0x9cc8ff).opacity(1 - p)))
            }
        }
        for start in [0.5, 2.8, 3.2, 4.75] where s > start && s < start + 0.55 {
            let p = (s - start) / 0.55
            for i in 0..<6 {
                let far = CGFloat(12 + i * 6), up = CGFloat(10 + (i * 7) % 15)
                ctx.fill(Path(CGRect(x: x + 78 + far * CGFloat(p), y: ground - 3 - up * CGFloat(sin(.pi * p)), width: 3, height: 3)), with: .color(Color(hex: 0x9cc8ff).opacity(1 - p * p)))
            }
        }

        var m = ctx
        m.translateBy(x: x, y: ground - 84 - hop / 2)
        m.scaleBy(x: 0.5, y: 0.5)
        m.translateBy(x: 100, y: 0)
        m.scaleBy(x: turned < 0 ? -width : width, y: 1)
        m.translateBy(x: -100, y: 0)
        let sway = (CGFloat(sin(s * 8)) * (s < 5.2 ? 1.4 : 0)).rounded() * 5
        if pixel {
            PixelMascot.draw(m, eyes: blink ? .closed : .open(dx: -4), rise: rise - (blink ? 0.3 : 0), lean: lean, kick: kick)
            for foot in kick ? [48.0] : [48.0, 118] { boots(m, x: foot, y: 150) }
            if kick { boots(m, x: 172 + lean * 10, y: 136 - rise * 10, one: true) }
            Pixels.cells(m, woolly[5...], x: 35 + lean * 10, y: 35 - rise * 10, cell: 5)
            Pixels.cells(m, woolly[..<5], x: 35 + lean * 10 + sway, y: 10 - rise * 10, cell: 5)
        } else {
            // Baobao has no legs to bend: he squashes, stretches and tips onto one skate.
            for foot in kick ? [60.0] : [60.0, 106] { boots(m, x: foot, y: 150) }
            m.translateBy(x: 100, y: 152)
            m.rotate(by: .degrees(Double(lean) * 5))
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -164)
            if kick { boots(m, x: 158, y: 142, one: true) }
            BaobaoMark(mood: .happy, blink: blink, pose: BaobaoPose(armL: kick ? 1.4 : 0.3, armR: kick ? 1.4 : 0.3)).paint(m)
            Pixels.cells(m, woolly[5...], x: 35, y: 43, cell: 5)
            Pixels.cells(m, woolly[..<5], x: 35 + sway, y: 18, cell: 5)
        }
    }

    /// A pair of skates (or `one`) under a foot whose sole is at `y` + 10.
    private static func boots(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, one: Bool = false) {
        let white = Color(hex: 0xe4e2d6), steel = Color(hex: 0x9a9a90)
        for dx in one ? [0.0] : [0.0, 20] { ctx.fill(Path(CGRect(x: x + dx, y: y, width: 14, height: 11)), with: .color(white)) }
        ctx.fill(Path(CGRect(x: x - 6, y: y + 13, width: one ? 26 : 46, height: 4)), with: .color(steel))
    }

    // MARK: The snowman

    private static func snow(_ ctx: GraphicsContext, snowX: CGFloat, home: CGFloat, ground: CGFloat, since s: Double, blink: Bool) {
        let top = ground - CGFloat(snowman.count) * cell
        // It works close up, then steps back.
        let x = home - Pixels.key(s, [(0, 14), (4.1, 14), (4.4, 0)])
        // Scoop, throw; fetch the hat from the ground and reach up; stoop for the carrot, then the buttons.
        let rise = Pixels.key(s, [(0, -1), (0.3, -1.4), (0.5, 1), (0.8, 0), (1.55, 0), (1.75, -1), (2.0, -0.6), (2.3, 1), (2.55, 0.6), (2.75, -1), (2.9, -0.8), (3.1, 0.3), (3.4, -0.4), (3.55, 0), (3.75, -0.5), (3.9, 0), (4.1, 0)])
        let hand = CGPoint(x: Pixels.key(s, [(0, 10), (0.3, 0), (0.5, 10), (0.9, 24), (1.55, 24), (1.75, 14), (2.3, 0), (2.5, 0), (2.75, 14), (2.9, 14), (3.1, -2), (3.25, -2), (3.4, 12), (3.55, -8), (3.75, 12), (3.9, -8), (4.1, 24)]),
                           y: Pixels.key(s, [(0, 140), (0.3, 146), (0.5, 30), (0.9, 108), (1.55, 108), (1.75, 146), (2.3, 38), (2.5, 38), (2.75, 146), (2.9, 146), (3.1, 72), (3.25, 72), (3.4, 120), (3.55, 94), (3.75, 126), (3.9, 110), (4.1, 108)]))

        // The snow: scooped and thrown up in a lump, it comes down as three balls, one on another.
        if s < 0.6 {
            Pixels.ball(ctx, x: snowX + 26, y: Pixels.key(s, [(0.3, Double(ground - 14)), (0.6, Double(ground - 88))]), r: Pixels.key(s, [(0, 5), (0.3, 14), (0.6, 22)]))
        } else if s < 1.5 {
            for (rest, r, from, to) in [(18.0, 20.0, 0.6, 0.95), (42, 15, 0.7, 1.2), (62, 11, 0.8, 1.42)] {
                let p = min(1, max(0, (s - from) / (to - from)))
                let high = Double(ground) - 70 - rest * 0.5
                Pixels.ball(ctx, x: snowX + 24 - CGFloat(p) * 2, y: CGFloat(high + (Double(ground) - rest - high) * p * p), r: CGFloat(r))
            }
        } else {
            let carrot = s >= 3.15, buttons = s >= 3.9 ? 2 : s >= 3.55 ? 1 : 0
            let rows = snowman.enumerated().map { y, row in
                let bare = y == 7 && !carrot || y == 11 && buttons < 1 || y == 13 && buttons < 2
                return !bare ? row : y == 7 ? "..swwwww....." : row.replacingOccurrences(of: "e", with: "w")
            }
            Pixels.cells(ctx, rows[5...], x: snowX, y: top + 5 * cell)
            if s >= 2.7 { Pixels.cells(ctx, rows[..<5], x: snowX, y: top) }
        }

        let working = s < 4.1
        var m = ctx
        m.translateBy(x: x, y: ground - 80)
        m.scaleBy(x: 0.5, y: 0.5)
        if PixelMascot.on {
            PixelMascot.draw(m, eyes: blink ? .closed : .open(dx: -4), rise: rise - (blink ? 0.4 : 0), lean: working ? -rise * 0.3 : 0, hand: working ? hand : nil)
        } else {
            m.translateBy(x: 100, y: 160)
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -168)
            // His arm turns to where the hand would be: down, out, or up.
            BaobaoMark(mood: working ? .happy : .idle, blink: blink, pose: BaobaoPose(armL: working ? min(2.2, max(0.2, (150 - hand.y) / 50)) : 0.15, armR: 0.15)).paint(m)
        }

        // The hat, held by its brim, set down askew and then straightened.
        if s >= 1.75 && s < 2.7 {
            let p = Pixels.key(s, [(2.0, 0), (2.4, 1)]), held = CGPoint(x: x + hand.x / 2 - 2, y: ground - 80 + hand.y / 2)
            var h = ctx
            h.translateBy(x: held.x + (snowX + 22 - held.x) * p, y: held.y + (top + 20 - held.y) * p)
            h.rotate(by: .degrees(Pixels.key(s, [(1.75, 70), (2.0, 50), (2.4, 14), (2.5, 14), (2.7, 0)])))
            Pixels.cells(h, snowman[..<5], x: -22, y: -20)
        }
    }

    /// The woolly hat, in 5-unit cells of the mascot's box: d dark wool, b blue. The first five rows are the pompom, which sways.
    private static let woolly = [
        "...................d.d.d..", "..................dbbdbd..", ".................dbdbbbd..", ".................dbbbbdd..", "..................dbbbd...",
        "...........ddddddddddd....", "........dddbbdbbbddddd....", "......ddbbdbbbdbbbdbdd....", ".....dbbbbbbdbbbdbbbbdd...",
        "....dbbdbbbbdbbbbdbbbdd...", "...dbbbbddbbbbddbbbbddbd..", "..dddddddddddddddddddddd..", ".dbbbbdbbbbbdbbbbbdbbbbdd.",
        ".dbbbbdbbbbbdbbbbbdbbbbdd.", ".dbbbbdbbbbbdbbbbbdbbbbdd.", "..dddddddddddddddddddddd..",
    ]
}
