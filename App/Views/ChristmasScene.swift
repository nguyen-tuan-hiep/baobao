import SwiftUI

/// Christmas, in a Santa hat: the mascot runs into the snowman, which breaks up and melts into the ice, and goes skating on it (a glide, a jump with a spin, another glide)
/// and stays on its skates; then it builds the snowman again: snow thrown up, three balls dropping into a pile, the hat, the carrot, the buttons.
enum ChristmasScene {
    nonisolated(unsafe) static let kit = SeasonEvent.Kit(
        name: "Christmas", note: "圣诞节 · A snowman and skates",
        label: { $0 % 2 == 1 ? ("Mascot on ice skates", "Builds a snowman") : ("Mascot beside a snowman", "Goes skating") },
        height: 132,
        // Neither the snowman nor its melting is interrupted.
        rest: { $0 % 2 == 1 ? melted + 0.5 : 4.5 }, fall: .init(count: 60, size: CGSize(width: 3, height: 3), colors: [0x9aa6b8], round: true, flakes: 16),
        scene: { draw($0, $1, t: $2, taps: $3) }, pill: PillDressing.christmas)

    // The snowman in 4-point cells: k hat, r its band, w snow, s snow in shade, e coal, o carrot. The hat is the first five rows.
    private static let snowman = [
        "...kkkkk.....", "...kkkkk.....", "...kkkkk.....", "...rrrrr.....", ".kkkkkkkkk...",
        "...swwww.....", "..swewwew....", "..swwwwoooo..", "..swwwwww....", "...ssww......",
        "..swwwwww....", ".swwwwewww...", ".swwwwwwww...", ".swwwwewww...", "..sswwwww....",
        ".sswwwwwwww..", "sswwwwwwwwww.", "sswwwwwwwwww.", "ssswwwwwwwww.", ".sssswwwwww..",
    ]
    /// The three balls it is made of, cut from it, so that nothing changes shape as they land: from which row, bottom one first. Where two overlap they are the same.
    private static let pile: [(row: Int, rows: [String])] = {
        let bare = snowman.map { $0.replacingOccurrences(of: "e", with: "w") }
        return [(13, ["...wwwww....."] + bare[14...]), (9, Array(bare[9...14])), (5, [bare[5], bare[6], "..swwwwww....", bare[8], bare[9]])]
    }()
    private static let cell = Pixels.cell

    /// When the mascot hits the snowman, and when that has melted and the skating starts, in seconds.
    private static let hit = 0.46, melted = 1.9

    static func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps) {
        let since = taps.ago, skating = taps.count % 2 == 1
        let ground = size.height - 10, snowX = size.width / 2 - 72, home = snowX + 50
        let blink = Pixels.blink(t)
        village(ctx, size, ground: ground, t: t)
        if skating {
            if since < melted { melt(ctx, snowX: snowX, ground: ground, since: since) }
            // It backs off, runs at the snowman and bounces off it, then hops onto its skates as the last of the snow goes.
            let on = since > melted - 0.25, x = home + Pixels.key(since, [(0, 0), (0.26, 14), (0.52, -28), (0.85, 0), (melted - 0.5, 0), (melted, -14)])
            skate(ctx, x: x, ground: ground + (on ? 0 : 4), since: max(0, since - melted), blink: blink || abs(since - hit - 0.08) < 0.12, skates: on, pose: since < melted ? charge(since) : stance(since - melted))
        } else {
            // How long it had been skating when it was called back to the snow.
            let skated = taps.recent.dropLast().last.map { $0.ago - since - melted } ?? 99
            snow(ctx, snowX: snowX, home: home, ground: ground, since: since, blink: blink, from: stance(skated))
        }
    }

    /// What stands on either side: a tree with its lights and presents, and a cottage with a fire in; pines beyond, out to a wide screen's edges.
    private static func village(_ ctx: GraphicsContext, _ size: CGSize, ground: CGFloat, t: Double) {
        let mid = size.width / 2, tree = mid - 146, house = mid + 100, lights: [UInt32] = [0xffc83d, 0xd8433a, 0x4585e6, 0xff8fb1]
        for (i, far) in stride(from: CGFloat(212), to: mid + 30, by: 58).enumerated() {
            let cell: CGFloat = i % 2 == 0 ? 4.6 : 3.6
            for x in [mid - far, mid + far] { Pixels.cells(ctx, Winter.pine[...], x: x - 6 * cell, y: ground - 13 * cell, cell: cell, flat: Flat.pine) }
        }

        Pixels.cells(ctx, Winter.pine[...], x: tree - 39, y: ground - 84.5, cell: 6.5, flat: Flat.pine)
        let bulbs: [(CGFloat, CGFloat)] = [(-4, -66), (6, -56), (-14, -46), (12, -40), (-3, -36), (-22, -27), (20, -23), (4, -22), (-30, -16), (-10, -17), (30, -15)]
        for (i, (x, y)) in bulbs.enumerated() {
            Pixels.box(ctx, tree + x - 2.5, ground + y, 5, 5, lights[i % 4], opacity: sin(t * 2.4 + Double(i) * 1.9) > -0.3 ? 1 : 0.35)
        }
        let glow = 0.25 + 0.12 * sin(t * 3)
        ctx.fill(Path(ellipseIn: CGRect(x: tree - 17, y: ground - 105, width: 34, height: 34)), with: .color(Color(hex: 0xffe08a).opacity(glow)))
        if Pixels.flat { ctx.fill(Icon.starPath(tree, ground - 88, 11), with: .color(Color(hex: 0xffc83d))) } else {
            Pixels.box(ctx, tree - 2.5, ground - 97, 5, 17, 0xffc83d); Pixels.box(ctx, tree - 8.5, ground - 91, 17, 5, 0xffc83d)
        }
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
        Pixels.cells(ctx, Winter.house[...], x: house, y: ground - 60.5, cell: 5.5, flat: Flat.house)
        for i in 0..<7 { Pixels.box(ctx, house + 6 + CGFloat(i) * 10, ground - 27 + CGFloat(i % 2) * 2, 4, 4, lights[i % 4], opacity: sin(t * 3 + Double(i) * 2.1) > -0.2 ? 1 : 0.35) }

        // Snow all along, and the ice it skates on.
        if Pixels.flat {
            Flat.drifts(ctx, to: size.width, y: ground)
            ctx.oval(mid + 4, ground + 5, 96, 5.5, 0xb4daf5)
        } else {
            for i in 0..<Int(size.width / 20) + 1 { Pixels.box(ctx, CGFloat(i) * 20, ground - (abs(CGFloat(i) * 20 + 10 - mid) < 92 ? 0 : CGFloat(i * 5 % 3) * 2), 20.4, 10, 0xeaf4fb) }
            Pixels.box(ctx, mid - 84, ground + 2, 176, 6, 0xb4daf5)
        }
        for x in [-60, -8, 40, 62] as [CGFloat] { Pixels.box(ctx, mid + x, ground + 4, 14, 2, 0xffffff) }
    }

    // MARK: Skating

    /// How it stands and how high it is as it runs at the snowman, `s` seconds after the tap.
    private static func charge(_ s: Double) -> (rise: CGFloat, lean: CGFloat, hop: CGFloat) {
        (rise: Pixels.key(s, [(0, 0), (0.24, -1.3), (0.4, 0.6), (0.52, -0.6), (0.68, 0.6), (0.9, -0.7), (1.05, 0), (melted - 0.55, 0), (melted - 0.45, -0.8), (melted - 0.25, 0.4), (melted, 0)]),
         lean: Pixels.key(s, [(0, 0), (0.24, 1), (0.4, -2), (0.52, -1.6), (0.7, 1.4), (0.95, 0)]),
         hop: Pixels.key(s, [(0.26, 0), (0.36, 10), (hit, 0), (0.52, 0), (0.68, 26), (0.85, 0), (melted - 0.5, 0), (melted - 0.25, 34), (melted, 0)]))
    }

    /// How it stands and how high it is, so long into its skating.
    private static func stance(_ s: Double) -> (rise: CGFloat, lean: CGFloat, hop: CGFloat) {
        // Crouch and push off, glide on one leg, gather, jump with a spin, land low, glide again, and stand.
        (rise: Pixels.key(s, [(0.3, 0), (0.5, -1), (0.75, 1.4), (1.7, 1.4), (1.9, 0), (2.1, -1.2), (2.25, 0), (2.8, 0), (2.9, -1.2), (3.15, -1), (3.4, 1.4), (4.4, 1.4), (4.6, 0), (4.8, -0.8), (5.1, 0)]),
         lean: Pixels.key(s, [(0.3, 0), (0.5, 0.4), (0.75, -2), (1.7, -1.6), (1.9, 0), (3.1, 0.4), (3.4, -2), (4.4, -1.6), (4.6, 0)]),
         hop: Pixels.key(s, [(2.2, 0), (2.5, 44), (2.8, 0)]))
    }

    private static func skate(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, since s: Double, blink: Bool, skates: Bool, pose: (rise: CGFloat, lean: CGFloat, hop: CGFloat)) {
        let (rise, lean, hop) = pose, spin = Pixels.key(s, [(2.2, 0), (2.8, 2 * .pi)])
        let kick = (0.62..<1.8).contains(s) || (3.27..<4.5).contains(s)
        // Its edges as it turns: never thinner than half, a mascot has a side too.
        let turned = cos(spin), width = max(0.55, abs(turned))
        let pixel = !Pixels.flat

        // Streaks on the ice, and snow sprayed up behind each push and at the landing.
        if kick {
            for i in 0..<3 {
                let p = (s * 1.6 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                Pixels.box(ctx, x + 46 + CGFloat(p) * 50, ground, 14 - CGFloat(p) * 10, 2, 0x9cc8ff, opacity: 1 - p)
            }
        }
        for start in [0.5, 2.8, 3.2, 4.75] where s > start && s < start + 0.55 {
            let p = (s - start) / 0.55
            for i in 0..<6 {
                let far = CGFloat(12 + i * 6), up = CGFloat(10 + (i * 7) % 15)
                Pixels.box(ctx, x + 78 + far * CGFloat(p), ground - 3 - up * CGFloat(sin(.pi * p)), 3, 3, 0x9cc8ff, opacity: 1 - p * p)
            }
        }

        var m = ctx
        m.translateBy(x: x, y: ground - 84 - hop / 2)
        m.scaleBy(x: 0.5, y: 0.5)
        m.translateBy(x: 100, y: 0)
        m.scaleBy(x: turned < 0 ? -width : width, y: 1)
        m.translateBy(x: -100, y: 0)
        let sway = CGFloat(sin(s * 8)) * (s < 5.2 ? 1 : 0)
        if pixel {
            PixelMascot.draw(m, eyes: blink ? .closed : .open(dx: -4), rise: rise - (blink ? 0.3 : 0), lean: lean, kick: kick)
            for foot in !skates ? [] : kick ? [48.0] : [48.0, 118] { boots(m, x: foot, y: 150) }
            if kick { boots(m, x: 172 + lean * 10, y: 136 - rise * 10, one: true) }
            m.translateBy(x: lean * 10, y: -rise * 10)
        } else {
            // Baobao has no legs to bend: he squashes, stretches and tips onto one skate.
            for foot in !skates ? [] : kick ? [60.0] : [60.0, 106] { boots(m, x: foot, y: 150) }
            m.translateBy(x: 100, y: 152)
            m.rotate(by: .degrees(Double(lean) * 5))
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -164)
            if kick { boots(m, x: 158, y: 142, one: true) }
            MascotMark(mood: .happy, blink: blink, pose: MascotPose(armL: kick ? 1.4 : 0.3, armR: kick ? 1.4 : 0.3, top: pressed)).paint(m)
        }
        santaHat(m, sway: sway)
    }

    /// A pair of skates (or `one`) under a foot whose sole is at `y` + 10.
    private static func boots(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, one: Bool = false) {
        for dx in one ? [0.0] : [0.0, 20] { Pixels.box(ctx, x + dx, y, 14, 11, Pixels.flat ? 0xe0483e : 0xe4e2d6) }
        Pixels.box(ctx, x - 6, y + 13, one ? 26 : 46, 4, 0x9a9a90)
    }

    /// What a hat does to a crest or a knot.
    private static let pressed = 0.1

    /// The Santa hat, in the mascot's box; its bobble swings with `sway` (-1 to 1).
    static func santaHat(_ ctx: GraphicsContext, sway: CGFloat = 0) {
        if Pixels.flat {
            var h = ctx.about(100, 78, turn: Double(sway) * 2.5)
            h.translateBy(x: 50, y: 14); h.scaleBy(x: 1.12, y: 0.95)
            Flat.santa(h)
        } else {
            Pixels.cells(ctx, santa[...], x: 48, y: 24, cell: 6)
            Pixels.cells(ctx, ["wwww", "wwww", ".ww."], x: 150, y: 60 - (sway > 0.4 ? 6 : 0), cell: 6)
        }
    }
    private static let santa = [
        "..........rrrrr......", ".......rrrrrrrrr.....", ".....rrrrrrrrrrrrr...", "....rrrrrrrrrRrrrrr..", "...rrrrrrrrrrrRRrrrr.", "..rrrrrrrrrrrrr.Rrrr.",
        ".rrrrrrrrrrrrrrr.....", ".rrrrrrrrrrrrrrr.....", "wwwwwwwwwwwwwwwww....", "wwwwwwwwwwwwwwwww....", ".sssssssssssssss.....",
    ]

    // MARK: The snowman

    /// Run into, it tips over, loses its hat and breaks up; what is left melts from below into a puddle that runs out into the ice.
    private static func melt(_ ctx: GraphicsContext, snowX: CGFloat, ground: CGFloat, since: Double) {
        let s = since - hit, rows = snowman.count, sunk = Pixels.key(s, [(0.12, 0), (0.95, 1)]), tip = Pixels.key(s, [(0, 0), (0.14, 1), (0.4, 0.8), (0.8, 1.2)])
        // The puddle, wider and wider, then flat into the ice.
        let wide = Pixels.key(s, [(0.1, 20), (0.8, 46)]), deep = Pixels.key(s, [(0.1, 0), (0.4, 5), (1, 5), (melted - hit, 0)])
        var c = ctx
        c.clip(to: Path(CGRect(x: snowX - 90, y: ground - 230, width: 220, height: 230)))
        if Pixels.flat {
            c.oval(snowX + 22, ground, wide, deep * 1.4, 0xb4daf5)
            // Slush spreading about its foot.
            c.oval(snowX + 22, ground, 18 + sunk * 16, sin(.pi * sunk) * 9, 0xf4f9fd)
            var b = c
            b.translateBy(x: snowX + 22 - tip * 4, y: ground + sunk * CGFloat(rows - 5) * cell)
            b.rotate(by: .degrees(Double(tip) * -13)); b.scaleBy(x: 1 + sunk * 0.15, y: 1); b.translateBy(x: -22, y: -CGFloat(rows) * cell)
            Pixels.cells(b, snowman[5...], x: 0, y: 5 * cell, flat: Flat.snowman(carrot: true, buttons: 2))
        } else {
            let half = (wide / cell).rounded() * cell
            if deep > 2 { Pixels.box(c, snowX + 24 - half, ground - cell, half * 2, cell, 0xb4daf5) }
            // On the grid: the rows gone into the ground; those just above it run wider, the lowest most; and the higher, the further over.
            let body = snowman[5...], gone = Int((sunk * CGFloat(body.count)).rounded()), slush = min(1, sunk * 4)
            let left = body.dropLast(gone).enumerated().map { y, row in
                let up = body.count - gone - 1 - y, more = up < 4 ? Int((slush * [5, 3, 2, 1][up]).rounded()) : 0
                let a = row.prefix { $0 == "." }.count, b = row.reversed().prefix { $0 == "." }.count, over = Int((tip * CGFloat(up) * 0.28).rounded())
                return String(repeating: ".", count: 10 + a - more - over) + String(repeating: "s", count: more) + row.dropFirst(a).dropLast(b) + String(repeating: "w", count: more)
            }
            Pixels.cells(c, left[...], x: snowX - 10 * cell, y: ground - CGFloat(left.count) * cell)
        }

        // Its hat is knocked off, turns over once, and goes down with the puddle.
        let flown = min(1, max(0, s / 0.75)), sinking = Pixels.key(s, [(0.8, 0), (1.15, 24)])
        var h = c
        h.translateBy(x: snowX + 22 - flown * 34, y: ground - 60 * (1 - flown * flown) - 44 * 4 * flown * (1 - flown) + sinking)
        h.rotate(by: .degrees(-360 * Double(flown)))
        Pixels.cells(h, snowman[..<5], x: -22, y: -20, flat: Flat.topHat)

        // Lumps of snow fly from where it was hit, and splash down as water.
        guard s > 0 else { return }
        for i in 0..<14 {
            let p = s / (0.5 + Double(i % 4) * 0.09)
            guard p < 1 else { continue }
            let away = CGFloat(-80 + (i * 47) % 121), up = CGFloat(20 + (i * 29) % 47), from = CGFloat(18 + (i * 11) % 36), side = CGFloat(p < 0.7 ? 5 + i % 3 * 2 : 4)
            Pixels.box(c, snowX + 24 + away * CGFloat(p), ground - from * CGFloat(1 - p * p) - up * CGFloat(sin(.pi * p)) - side, side, side, p < 0.7 ? (i % 3 == 0 ? 0xb7d0ee : 0xeaf4fb) : 0x9cc8ff)
        }
    }
    private static func snow(_ ctx: GraphicsContext, snowX: CGFloat, home: CGFloat, ground: CGFloat, since s: Double, blink: Bool, from skating: (rise: CGFloat, lean: CGFloat, hop: CGFloat)) {
        let top = ground - CGFloat(snowman.count) * cell
        // It works close up, then steps back.
        let x = home - Pixels.key(s, [(0, 14), (4.1, 14), (4.4, 0)])
        // Scoop, throw; fetch the hat from the ground and reach up; stoop for the carrot, then the buttons.
        let bent = Pixels.key(s, [(0, -1), (0.3, -1.4), (0.5, 1), (0.8, 0), (1.55, 0), (1.75, -1), (2.0, -0.6), (2.3, 1), (2.55, 0.6), (2.75, -1), (2.9, -0.8), (3.1, 0.3), (3.4, -0.4), (3.55, 0), (3.75, -0.5), (3.9, 0), (4.1, 0)])
        let hand = CGPoint(x: Pixels.key(s, [(0, 10), (0.3, 0), (0.5, 10), (0.9, 24), (1.55, 24), (1.75, 14), (2.3, 0), (2.5, 0), (2.75, 14), (2.9, 14), (3.1, -2), (3.25, -2), (3.4, 12), (3.55, -8), (3.75, 12), (3.9, -8), (4.1, 24)]),
                           y: Pixels.key(s, [(0, 140), (0.3, 146), (0.5, 30), (0.9, 108), (1.55, 108), (1.75, 146), (2.3, 38), (2.5, 38), (2.75, 146), (2.9, 146), (3.1, 72), (3.25, 72), (3.4, 120), (3.55, 94), (3.75, 126), (3.9, 110), (4.1, 108)]))

        // The snow: a ball scooped out of the ground and thrown up, with two smaller ones behind it; they come down one on another.
        if s < 1.5 {
            // Where each hides behind the first at the top: `behind`, below its own place in the pile.
            let up = 66.0, balls: [(behind: Double, from: Double, to: Double)] = Pixels.flat ? [(0, 0.6, 0.95), (17.6, 0.7, 1.1), (33.2, 0.85, 1.3)] : [(0, 0.6, 0.95), (16, 0.7, 1.1), (36, 0.85, 1.3)]
            var c = ctx
            c.clip(to: Path(CGRect(x: snowX - 20, y: ground - 200, width: 100, height: 200)))
            // Behind the first until it has dropped clear, then piled as the snowman is drawn.
            for i in s < 0.6 ? [0] : s < 0.8 ? [2, 1, 0] : [0, 1, 2] {
                let q = balls[i], p = min(1, max(0, (s - q.from) / (q.to - q.from)))
                let y = s < 0.6 ? Pixels.key(s, [(0, 38), (0.3, 0), (0.6, -up)]) : CGFloat((q.behind - up) * (1 - p * p))
                if Pixels.flat {
                    Flat.ball(c, snowX + 22, ground - [18, 35.6, 51.2][i] + y, [18.4, 14.4, 10.8][i])
                } else {
                    Pixels.cells(c, pile[i].rows[...], x: snowX, y: top + CGFloat(pile[i].row) * cell + y)
                }
            }
        } else {
            let carrot = s >= 3.15, buttons = s >= 3.9 ? 2 : s >= 3.55 ? 1 : 0
            let rows = snowman.enumerated().map { y, row in
                let bare = y == 7 && !carrot || y == 11 && buttons < 1 || y == 13 && buttons < 2
                return !bare ? row : y == 7 ? "..swwwwww...." : row.replacingOccurrences(of: "e", with: "w")
            }
            Pixels.cells(ctx, rows[5...], x: snowX, y: top + 5 * cell, flat: Flat.snowman(carrot: carrot, buttons: buttons))
            if s >= 2.7 { Pixels.cells(ctx, rows[..<5], x: snowX, y: top, flat: Flat.topHat) }
        }

        // Out of whatever it was doing on the ice, not at once.
        let still = Pixels.key(s, [(0, 1), (0.25, 0)]), rise = bent + (skating.rise - bent) * still
        let working = s < 4.1, lean = (working ? -bent * 0.3 : 0) * (1 - still) + skating.lean * still
        var m = ctx
        m.translateBy(x: x, y: ground - 80 - (skating.hop / 2 + 4) * still)
        m.scaleBy(x: 0.5, y: 0.5)
        if !Pixels.flat {
            PixelMascot.draw(m, eyes: blink ? .closed : .open(dx: -4), rise: rise - (blink ? 0.4 : 0), lean: lean, hand: working ? hand : nil)
            m.translateBy(x: lean * 10, y: -(rise - (blink ? 0.4 : 0)) * 10)
        } else {
            m.translateBy(x: 100, y: 160)
            m.rotate(by: .degrees(Double(skating.lean * still) * 5))
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -168)
            // His arm turns to where the hand would be: down, out, or up.
            MascotMark(mood: working ? .happy : .idle, blink: blink, pose: MascotPose(armL: working ? min(2.2, max(0.2, (150 - hand.y) / 50)) : 0.15, armR: 0.15, top: pressed)).paint(m)
        }
        santaHat(m)

        // The hat, held by its brim, set down askew and then straightened.
        if s >= 1.75 && s < 2.7 {
            let p = Pixels.key(s, [(2.0, 0), (2.4, 1)]), held = CGPoint(x: x + hand.x / 2 - 2, y: ground - 80 + hand.y / 2)
            var h = ctx
            h.translateBy(x: held.x + (snowX + 22 - held.x) * p, y: held.y + (top + 20 - held.y) * p)
            h.rotate(by: .degrees(Pixels.key(s, [(1.75, 70), (2.0, 50), (2.4, 14), (2.5, 14), (2.7, 0)])))
            Pixels.cells(h, snowman[..<5], x: -22, y: -20, flat: Flat.topHat)
        }
    }

    /// The woolly hat, in 5-unit cells of the mascot's box: d dark wool, b blue. The first five rows are the pompom, which sways.
    static let woolly = [
        "...................d.d.d..", "..................dbbdbd..", ".................dbdbbbd..", ".................dbbbbdd..", "..................dbbbd...",
        "...........ddddddddddd....", "........dddbbdbbbddddd....", "......ddbbdbbbdbbbdbdd....", ".....dbbbbbbdbbbdbbbbdd...",
        "....dbbdbbbbdbbbbdbbbdd...", "...dbbbbddbbbbddbbbbddbd..", "..dddddddddddddddddddddd..", ".dbbbbdbbbbbdbbbbbdbbbbdd.",
        ".dbbbbdbbbbbdbbbbbdbbbbdd.", ".dbbbbdbbbbbdbbbbbdbbbbdd.", "..dddddddddddddddddddddd..",
    ]
}
