import SwiftUI

/// The events' pictures for the flat mascots, Baobao and Huhu: each stands in for the pixel rows it is passed beside to
/// `Pixels.cells`, in the same box, at 10 units to a cell. Flat fills only, with one cut shade, like the mascots.
enum Flat {
    typealias Art = (GraphicsContext) -> Void

    private static let snow: UInt32 = 0xf4f9fd, frost: UInt32 = 0xc4d8f0, gold: UInt32 = 0xffc83d, red: UInt32 = 0xe0483e, wine: UInt32 = 0xb93029
    private static let leafy: UInt32 = 0x5aa84e, forest: UInt32 = 0x3d8443, wood: UInt32 = 0x9a5a2a, bark: UInt32 = 0x7a4426, ink: UInt32 = 0x3a2418, orange: UInt32 = 0xf39234, rust: UInt32 = 0xd8701f

    // MARK: Building blocks

    /// `path` in its shade, and then lit from the top left: the shade is what is left along the right and the bottom.
    static func shaded(_ ctx: GraphicsContext, _ path: Path, _ lit: UInt32, _ shade: UInt32, dx: CGFloat, dy: CGFloat) {
        ctx.fill(path, with: .color(Color(hex: shade)))
        var c = ctx
        c.clip(to: path); c.translateBy(x: -dx, y: -dy)
        c.fill(path, with: .color(Color(hex: lit)))
    }

    static func ball(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32 = snow, _ shade: UInt32 = frost) {
        shaded(ctx, Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), lit, shade, dx: r * 0.2, dy: r * 0.14)
    }

    /// Ground, water or hills from edge to edge: `top` is its height at x, and it reaches down to `bottom`.
    static func strip(_ ctx: GraphicsContext, to width: CGFloat, bottom: CGFloat, _ hex: UInt32, opacity: Double = 1, top: (CGFloat) -> CGFloat) {
        var p = Path()
        p.move(to: CGPoint(x: 0, y: bottom))
        for x in stride(from: CGFloat(0), through: width + 4, by: 2) { p.addLine(to: CGPoint(x: x, y: top(x))) }
        p.addLine(to: CGPoint(x: width + 4, y: bottom)); p.closeSubpath()
        ctx.fill(p, with: .color(Color(hex: hex).opacity(opacity)))
    }

    /// Snow lying along the ground at `y`.
    static func drifts(_ ctx: GraphicsContext, to width: CGFloat, y: CGFloat) {
        strip(ctx, to: width, bottom: y + 10, snow) { y - 1.5 - sin($0 * 0.05) * 2 - sin($0 * 0.021 + 1) * 1.5 }
        strip(ctx, to: width, bottom: y + 10, frost) { y + 6 - sin($0 * 0.04 + 2) * 1.2 }
    }

    /// A line through `points`, thick in the middle and pointed at both ends: a frond, a blade.
    static func blade(_ points: [CGPoint], _ width: CGFloat) -> Path {
        var over: [CGPoint] = [], under: [CGPoint] = []
        for (i, p) in points.enumerated() {
            let a = points[max(0, i - 1)], b = points[min(points.count - 1, i + 1)], long = max(0.01, hypot(b.x - a.x, b.y - a.y))
            let w = width / 2 * sin(.pi * (0.12 + 0.88 * CGFloat(i) / CGFloat(points.count - 1)))
            over.append(CGPoint(x: p.x + (b.y - a.y) / long * w, y: p.y - (b.x - a.x) / long * w))
            under.append(CGPoint(x: p.x - (b.y - a.y) / long * w, y: p.y + (b.x - a.x) / long * w))
        }
        return Path { $0.addLines(over + under.reversed()); $0.closeSubpath() }
    }

    /// A small fallen leaf about the origin, 20 long, with its vein.
    static func fallen(_ ctx: GraphicsContext, _ hex: UInt32) {
        ctx.shape("M-10 0Q-4 -8 3 -6Q8 -4 10 0Q8 4 3 6Q-4 8 -10 0Z", hex)
        ctx.line("M-13 0H5", 0x7a4426, 1)
    }

    /// Five petals about a heart.
    static func blossom(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ hex: UInt32, heart: UInt32 = 0xfff2b8) {
        for i in 0..<5 {
            let a = Double(i) * 2 * .pi / 5 - .pi / 2
            ctx.dot(x + cos(a) * r * 0.62, y + sin(a) * r * 0.62, r * 0.5, hex)
        }
        ctx.dot(x, y, r * 0.34, heart)
    }

    // MARK: Winter and Christmas

    /// 12 × 13.
    static let pine: Art = { c in
        c.box(51, 106, 18, 24, 3, bark)
        for (tier, dark, flakes) in [
            ("M60 44Q64 44 67 48L113 104Q119 114 106 114H14Q1 114 7 104L53 48Q56 44 60 44Z", "M64 44L113 104Q119 114 106 114H78Q88 80 64 44Z", "M14 109Q30 116 44 109M76 109Q90 116 106 109"),
            ("M60 20Q64 20 67 24L99 70Q105 80 93 80H27Q15 80 21 70L53 24Q56 20 60 20Z", "M64 20L99 70Q105 80 93 80H74Q82 50 64 20Z", "M28 75Q42 82 54 75M72 75Q82 81 93 75"),
            ("M60 0Q64 0 67 4L87 38Q92 47 81 47H39Q28 47 33 38L53 4Q56 0 60 0Z", "M64 0L87 38Q92 47 81 47H70Q76 24 64 0Z", "M40 43Q50 49 60 43"),
        ] { c.shape(tier, leafy); c.shape(dark, forest); c.line(flakes, snow, 7) }
        c.shape("M60 0Q64 0 67 4L78 23Q70 27 65 21Q60 27 55 21Q50 27 42 23L53 4Q56 0 60 0Z", snow)
    }

    /// 14 × 11.
    static let house: Art = { c in
        c.box(10, 40, 120, 70, 5, 0xb8703c); c.box(100, 40, 30, 70, 5, wood)
        c.shape("M53 110V84Q53 70 70 70Q87 70 87 84V110Z", wine); c.dot(80, 92, 3, gold)
        for x in [CGFloat(19), 96] { c.box(x - 3, 65, 31, 27, 6, bark); c.box(x, 68, 25, 21, 4, 0xffd95a); c.line("M\(x + 12.5) 68V89M\(x) 78.5H\(x + 25)", bark, 3) }
        c.shape("M62 4Q70 -3 78 4L137 50Q145 62 131 64Q121 65 116 58Q109 70 98 60Q89 71 78 60Q70 70 60 60Q49 71 40 59Q31 69 23 59Q18 65 9 64Q-5 62 3 50Z", snow)
        c.shape("M72 -1Q76 1 78 4L137 50Q145 62 131 64Q121 65 116 58Q109 70 98 60Q106 30 72 -1Z", frost)
    }

    /// 6 × 13.
    static let lamp: Art = { c in
        c.box(26, 58, 8, 66, 3, 0x4a4a52); c.box(15, 118, 30, 12, 5, 0x4a4a52); c.box(20, 66, 20, 6, 3, 0x4a4a52)
        c.shape("M9 22H51L43 60H17Z", gold); c.shape("M18 24H36L32 58H20Z", 0xffe9a0)
        c.line("M10 22L18 60M50 22L42 60M30 22V60M16 60H44", 0x4a4a52, 4)
        c.shape("M4 24Q8 8 30 6Q52 8 56 24Z", 0x4a4a52); c.shape("M8 15Q14 2 30 2Q46 2 52 15Q46 19 41 14Q35 20 30 14Q24 20 19 14Q14 19 8 15Z", snow)
    }

    /// The mascot's scarf, in its box.
    static let scarf: Art = { c in
        c.shape("M118 146L142 142L148 172Q138 178 127 175Z", wine); c.line("M127 169L147 165", snow, 4)
        c.shape("M27 128Q100 158 173 128Q180 138 173 145Q100 174 27 145Q20 138 27 128Z", red); c.line("M33 143Q100 167 167 143", wine, 4)
    }

    /// 13 × 5, for the snowman's head.
    static let topHat: Art = { c in
        c.shape("M31 5Q55 -3 79 5L76 44H34Z", 0x4a4a52); c.shape("M66 1Q73 2 79 5L76 44H64Z", 0x35353c)
        c.shape("M32.500 27H77.500L76.500 38H33.500Z", red); c.box(8, 37, 94, 13, 6.5, 0x4a4a52)
    }

    /// 13 × 15: the snowman under its hat, as far as it is dressed.
    static func snowman(carrot: Bool, buttons: Int) -> Art {
        { c in
            ball(c, 55, 105, 46); ball(c, 55, 61, 36); ball(c, 55, 22, 27)
            c.dot(45, 17, 4, ink); c.dot(68, 17, 4, ink); c.line("M44 34Q54 41 64 36", ink, 3.5)
            if carrot { c.shape("M57 21Q80 23 101 30Q105 32 100 33Q78 35 57 33Q51 27 57 21Z", orange) } else { c.dot(57, 27, 2.5, frost) }
            for y in [CGFloat(56), 74].prefix(buttons) { c.dot(57, y, 4.5, ink) }
        }
    }

    /// 26 × 11, the woolly hat; and 26 × 5 above it, its pompom, which sways on its own.
    static let wool: Art = { c in
        c.shape("M26 66Q34 22 104 6Q170 -10 206 6Q230 26 236 66Z", 0x4585e6); c.shape("M176 -1Q196 0 206 6Q230 26 236 66H206Q212 26 176 -1Z", 0x2f69c4)
        c.line("M48 44L64 30L80 44L96 28L112 42L128 26L144 40L160 24L176 38L192 24L208 40", snow, 7)
        for x in [CGFloat(72), 104, 136, 168, 200] { c.dot(x, 13 + abs(x - 150) * 0.1 , 4.5, 0xffd95a) }
        c.box(4, 54, 252, 54, 24, 0x173f7d)
        for x in stride(from: CGFloat(26), through: 234, by: 23) { c.box(x - 7, 60, 14, 42, 7, 0x2f69c4) }
    }
    static let pompom: Art = { c in
        for i in 0..<10 { let a = Double(i) * .pi / 5; c.dot(200 + cos(a) * 20, 30 + sin(a) * 20, 9, i < 4 ? frost : snow) }
        ball(c, 200, 30, 22)
    }

    // MARK: Lunar New Year

    /// 26 × 12, a lion dance head worn as a hat.
    static let lion: Art = { c in
        for (x, turn) in [(CGFloat(26), -24.0), (234, 24)] { let e = c.about(x, 44, turn: turn); e.oval(x, 40, 24, 28, snow); e.oval(x, 42, 14, 18, gold) }
        c.shape("M22 100Q16 14 130 6Q244 14 238 100Z", red); c.shape("M190 16Q240 34 238 100H214Q222 42 190 16Z", wine)
        c.line("M40 52Q56 22 92 30M220 52Q204 22 168 30", gold, 9)
        c.shape("M130 -14Q150 0 148 24Q130 40 112 24Q110 0 130 -14Z", gold); c.dot(130, 14, 9, leafy)
        for x in [CGFloat(82), 178] { c.oval(x, 58, 27, 25, snow); c.oval(x, 59, 20, 18.5, 0xffffff); c.dot(x + (x < 130 ? 4 : -4), 61, 12, ink); c.dot(x + (x < 130 ? 8 : 0), 56, 4, 0xffffff) }
        c.shape("M112 66Q130 48 148 66Q152 82 130 84Q108 82 112 66Z", gold); c.dot(122, 75, 3.5, wine); c.dot(138, 75, 3.5, wine)
        c.line("M16 96Q130 78 244 96", gold, 11)
        for i in 0..<13 { c.oval(10 + CGFloat(i) * 20, 106 - 6 * sin(.pi * CGFloat(i) / 12), 13, 12, i % 2 == 0 ? snow : frost) }
    }

    /// 8 × 8, a paper lantern with its tassel.
    static let lantern: Art = { c in paper(c); c.line("M40 60V78", gold, 5); c.dot(40, 66, 5, wine) }
    private static let paper: Art = { c in
        shaded(c, Path(ellipseIn: CGRect(x: 1, y: 6, width: 78, height: 52)), red, wine, dx: 9, dy: 5)
        c.line("M40 8Q12 32 40 57M40 8Q68 32 40 57M40 8V57", 0xffb347, 3)
        c.box(26, 0, 28, 10, 4, gold); c.box(26, 53, 28, 9, 4, gold)
    }

    // MARK: Dragon Boat

    /// 10 × 8, a rice dumpling in its leaf.
    static let zongzi: Art = { c in
        c.shape("M42 5Q50 -3 58 5L97 66Q103 80 88 80H12Q-3 80 3 66Z", 0xfbf0d2); c.shape("M50 -1Q55 0 58 5L97 66Q103 80 88 80H74Q88 46 50 -1Z", 0xeedbac)
        c.shape("M22 36Q34 50 50 52Q66 50 78 36L97 66Q103 80 88 80H12Q-3 80 3 66Z", leafy); c.shape("M78 36L97 66Q103 80 88 80H54Q72 62 78 36Z", forest)
        c.line("M12 66Q50 78 88 66", red, 4.5)
        c.dot(41, 34, 4, ink); c.dot(59, 34, 4, ink); c.line("M46 41Q50 45 54 41", ink, 3); c.dot(34, 41, 3.5, 0xf8a3a6); c.dot(66, 41, 3.5, 0xf8a3a6)
    }

    /// 12 × 10, the dragon at the bow.
    static let dragon: Art = { c in
        c.line("M58 22Q50 4 34 4M78 24Q80 6 66 -4", gold, 8)
        for (x, y) in [(88, 18), (104, 34), (113, 54), (118, 76)] as [(CGFloat, CGFloat)] { c.dot(x, y, 13, gold) }
        c.shape("M124 100Q122 44 96 28Q74 12 50 20Q34 26 28 36L8 38Q-3 42 0 53Q6 60 18 57L38 58L40 74Q46 88 62 100Z", leafy)
        c.shape("M124 100Q122 44 96 28Q86 21 76 19Q104 48 98 100Z", forest)
        c.shape("M16 57L40 55L42 74L24 72Q12 68 16 57Z", wine); c.shape("M20 68Q30 74 44 70L50 80Q36 88 22 82Q12 76 20 68Z", leafy); c.shape("M22 56H30L26 64Z", 0xffffff)
        c.dot(52, 38, 10, 0xffffff); c.dot(49, 39, 5.5, ink); c.line("M40 28Q50 20 62 28", forest, 5); c.dot(10, 46, 3, forest)
    }
    /// 6 × 5, and its tail at the stern.
    static let dragonTail: Art = { c in
        c.shape("M0 50Q24 46 30 22Q34 2 60 -2Q52 8 58 18Q46 18 48 30Q46 52 14 54Z", leafy); c.shape("M60 -2Q52 8 58 18Q50 18 48 24Q40 16 42 6Q50 -1 60 -2Z", gold)
    }

    /// The hull about `x`, 148 long and 20 deep.
    static func hull(_ ctx: GraphicsContext, x: CGFloat, deck: CGFloat, paint: UInt32, dark: UInt32) {
        var c = ctx
        c.translateBy(x: x, y: deck)
        c.shape("M-74 0H74Q70 18 48 20H-48Q-70 18 -74 0Z", paint); c.shape("M-68 11Q0 17 68 11Q62 19 48 20H-48Q-62 19 -68 11Z", dark)
        c.box(-76, -2, 152, 6, 3, gold)
        for i in 0..<9 { c.dot(-60 + CGFloat(i) * 15, 9, 2.6, gold) }
    }

    // MARK: Mid-Autumn

    /// 12 × 5.
    static let mooncake: Art = { c in
        for x in stride(from: CGFloat(10), through: 110, by: 16.6) { c.box(x - 10, 14, 20, 38 - abs(x - 60) * 0.1, 9, Int(x / 16.6) % 2 == 0 ? 0xc27f2f : 0xb06e25) }
        c.oval(60, 16, 60, 16, 0xe2a344); c.oval(60, 14, 50, 11.5, 0xf5c676)
        for i in 0..<6 { let a = Double(i) * .pi / 3; c.oval(60 + cos(a) * 24, 14 + sin(a) * 5.5, 9, 3.4, 0xd99a3a) }
        c.oval(60, 14, 7, 3, 0xd99a3a)
    }

    /// 8 × 8, the jade rabbit, facing right.
    static let rabbit: Art = { c in
        for (x, turn) in [(CGFloat(36), -14.0), (50, 8)] { let e = c.about(x, 26, turn: turn); e.oval(x, 9, 7, 18, x < 40 ? frost : snow); e.oval(x, 10, 3, 12, 0xffa9bb) }
        ball(c, 6, 60, 8); shaded(c, Path(ellipseIn: CGRect(x: 2, y: 36, width: 60, height: 44)), snow, frost, dx: 9, dy: 6)
        ball(c, 47, 34, 18); c.dot(54, 31, 3.2, ink); c.dot(50, 40, 3.6, 0xf8a3a6); c.oval(58, 56, 9, 5.5, snow)
    }

    /// 14 × 5.
    static let cloud: Art = { c in
        c.box(2, 20, 136, 30, 15, frost); c.box(2, 18, 136, 26, 13, snow)
        for (x, y, r) in [(34, 26, 17), (62, 19, 22), (94, 24, 17)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, snow) }
    }

    /// 8 × 8, a sky lantern, its middle clear for a word.
    static let sky: Art = { c in
        c.shape("M16 0H64Q82 0 79 18L69 58Q67 64 60 64H20Q13 64 11 58L1 18Q-2 0 16 0Z", 0xffcf52); c.shape("M58 0H64Q82 0 79 18L69 58Q67 64 60 64H52Q66 30 58 0Z", orange)
        c.box(12, 57, 56, 9, 4, rust); c.shape("M40 64Q49 72 40 80Q31 72 40 64Z", 0xffe08a)
    }

    /// The crescent about the origin, its hollow at the top.
    private static let crescent = Path(ellipseIn: CGRect(x: -57, y: -57, width: 114, height: 114)).subtracting(Path(ellipseIn: CGRect(x: -46, y: -78, width: 102, height: 102)))
    static let moon: Art = { c in
        shaded(c, crescent, 0xffe08a, 0xf5cb5c, dx: 6, dy: 5)
        for (x, y, r) in [(-34, 31, 5), (-6, 43, 6.5), (26, 36, 4.5)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, r * 1.2, r, 0xf0c553) }
    }

    // MARK: Halloween

    /// 14 × 12, a lit pumpkin.
    static let pumpkin: Art = { c in
        c.shape("M60 28Q58 8 78 0L88 10Q78 16 80 28Z", leafy)
        for (x, rx, hex) in [(28, 27, rust), (112, 27, rust), (46, 32, orange), (94, 32, 0xe67f27), (70, 28, 0xfaa548)] as [(CGFloat, CGFloat, UInt32)] { c.oval(x, 72, rx, 47, hex) }
        c.shape("M34 62L47 42L60 62ZM80 62L93 42L106 62ZM64 74L70 65L76 74Z", 0xffe27a)
        c.shape("M28 80Q70 92 112 80Q104 108 70 109Q36 108 28 80ZM56 86L62 95L68 87ZM80 87L86 95L91 85Z", 0xffe27a)
    }

    /// 10 × 9.
    static let tomb: Art = { c in
        c.shape("M6 90V42Q6 0 50 0Q94 0 94 42V90Z", 0xa9b2c2); c.shape("M58 0Q94 4 94 42V90H78V42Q80 14 58 0Z", 0x858fa3)
        c.line("M32 34H68M38 52H62", 0x6f7889, 6); c.box(-3, 82, 106, 10, 5, 0x858fa3)
    }

    /// 26 × 11, a witch's hat; `sway` bends its tip.
    static func witchHat(sway: CGFloat = 0) -> Art {
        { c in
            c.oval(130, 98, 130, 13, 0x5f3c9c)
            let tip = 168 + sway * 14
            var cone = Path()
            cone.move(to: CGPoint(x: 66, y: 98)); cone.addQuadCurve(to: CGPoint(x: 116, y: 18), control: CGPoint(x: 104, y: 60))
            cone.addQuadCurve(to: CGPoint(x: tip, y: 8), control: CGPoint(x: 134, y: -14)); cone.addQuadCurve(to: CGPoint(x: 152, y: 34), control: CGPoint(x: 148, y: 12))
            cone.addQuadCurve(to: CGPoint(x: 194, y: 98), control: CGPoint(x: 160, y: 66)); cone.addQuadCurve(to: CGPoint(x: 66, y: 98), control: CGPoint(x: 130, y: 112)); cone.closeSubpath()
            shaded(c, cone, 0x7d56bf, 0x5f3c9c, dx: 20, dy: 0)
            c.shape("M76 82Q130 96 185 82L194 98Q130 112 66 98Z", orange); c.box(118, 84, 24, 22, 5, gold); c.box(124, 90, 12, 10, 2, 0x5f3c9c)
        }
    }

    /// 7 × 4, its wings up or down.
    static let bats: [Art] = [
        { c in c.shape("M35 14Q20 12 2 0Q0 16 8 28Q15 20 22 28Q29 21 35 38Q41 21 48 28Q55 20 62 28Q70 16 68 0Q50 12 35 14Z", 0x6a45a8); batHead(c, 16) },
        { c in c.shape("M35 8Q18 0 0 38Q8 28 14 34Q20 24 27 32Q31 26 35 36Q39 26 43 32Q50 24 56 34Q62 28 70 38Q52 0 35 8Z", 0x6a45a8); batHead(c, 10) },
    ]
    private static func batHead(_ c: GraphicsContext, _ y: CGFloat) {
        c.shape("M27 \(y - 12)L33 \(y - 6)H37L43 \(y - 12)L44 \(y)H26Z", 0x6a45a8); c.dot(35, y, 9, 0x6a45a8); c.dot(31.5, y - 1, 2, gold); c.dot(38.5, y - 1, 2, gold)
    }

    /// 16 × 12, a sheet with a hole for the face, its hem rippling.
    static func sheet(t: Double) -> Art {
        { c in
            var p = Path()
            p.move(to: CGPoint(x: -2, y: 124)); p.addCurve(to: CGPoint(x: 80, y: 0), control1: CGPoint(x: 0, y: 50), control2: CGPoint(x: 28, y: 0))
            p.addCurve(to: CGPoint(x: 162, y: 124), control1: CGPoint(x: 132, y: 0), control2: CGPoint(x: 160, y: 50))
            for i in (0..<5).reversed() {
                let x = -2 + CGFloat(i) * 32.8
                p.addQuadCurve(to: CGPoint(x: x, y: 124), control: CGPoint(x: x + 16.4, y: 146 + sin(t * 4 + Double(i) * 1.2) * 9))
            }
            p.closeSubpath()
            p = p.subtracting(Path(ellipseIn: CGRect(x: 32, y: 50, width: 96, height: 66)))
            shaded(c, p, 0xffffff, frost, dx: 9, dy: 5)
        }
    }

    /// 16 × 4, the pumpkin Baobao sits in, and 16 × 4 the cap over his head.
    static let shell: Art = { c in
        let rind = SVGPath.cached("M4 0Q22 14 36 5Q58 20 80 8Q102 20 124 5Q138 14 156 0Q168 38 126 40H34Q-8 38 4 0Z")
        shaded(c, rind, orange, rust, dx: 12, dy: 5); c.line("M44 12Q38 26 46 37M80 13V38M116 12Q122 26 114 37", rust, 4)
    }
    static let lid: Art = { c in
        c.shape("M0 38Q14 2 80 2Q146 2 160 38Q140 48 124 38Q102 50 80 40Q58 50 36 38Q20 48 0 38Z", orange); c.shape("M110 4Q150 12 160 38Q140 48 124 38Q130 20 110 4Z", rust)
        c.line("M58 5Q46 20 48 38M102 5Q114 20 112 38", rust, 5); c.shape("M70 6Q68 -16 86 -26L98 -16Q88 -8 90 6Z", leafy); c.shape("M88 -2Q104 -18 122 -6Q108 8 88 -2Z", 0x6fbf5e)
    }

    /// The bristles of the witch's broom, tied at `x`, `y`.
    static func bristles(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat) {
        var c = ctx
        c.translateBy(x: x, y: y)
        c.shape("M0 -9Q26 -24 52 -18L46 -10L58 -5L48 1L58 8L46 11L50 20Q24 24 0 9Z", gold); c.shape("M0 2Q28 6 48 1L58 8L46 11L50 20Q24 24 0 9Z", 0xd99a1e); c.box(-7, -10, 11, 20, 4, red)
    }

    /// The vampire's cape behind him: its top and its hem's half widths, and how far the hem blows to the left.
    static func cape(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, hem: CGFloat, blow: CGFloat) {
        func cloth(_ inset: CGFloat) -> Path {
            Path { p in
                p.move(to: CGPoint(x: x - 41 + inset, y: ground - 66 + inset * 2))
                p.addQuadCurve(to: CGPoint(x: x - hem - blow + inset, y: ground - 1), control: CGPoint(x: x - 46 + inset, y: ground - 24))
                for i in 1...4 {
                    let a = x - hem - blow + inset, wide = hem * 2 + blow - inset * 2
                    p.addQuadCurve(to: CGPoint(x: a + wide * CGFloat(i) / 4, y: ground - 1), control: CGPoint(x: a + wide * (CGFloat(i) - 0.5) / 4, y: ground - 9))
                }
                p.addQuadCurve(to: CGPoint(x: x + 41 - inset, y: ground - 66 + inset * 2), control: CGPoint(x: x + 46 - inset, y: ground - 24))
                // The collar stands up in two points behind his head.
                p.addQuadCurve(to: CGPoint(x: x, y: ground - 46), control: CGPoint(x: x + 20, y: ground - 58)); p.addQuadCurve(to: CGPoint(x: x - 41 + inset, y: ground - 66 + inset * 2), control: CGPoint(x: x - 20, y: ground - 58))
                p.closeSubpath()
            }
        }
        ctx.fill(cloth(0), with: .color(Color(hex: 0x432a73))); ctx.fill(cloth(5), with: .color(Color(hex: wine)))
    }

    /// His slicked hair, down to a point, and his collar and fangs, in the mascot's box.
    static let vampire: Art = { c in
        c.shape("M42 88Q50 44 100 42Q150 44 158 88Q146 68 126 68Q108 68 100 86Q92 68 74 68Q54 68 42 88Z", 0x35245c); c.shape("M118 45Q150 52 158 88Q148 71 134 68Q134 54 118 45Z", 0x261844)
        c.shape("M89 118H96L92.500 127ZM104 118H111L107.500 127Z", 0xffffff)
    }

    // MARK: The seasons

    /// 16 × 10, a swallow kite.
    static let kite: Art = { c in
        c.shape("M70 54L36 100Q60 98 80 70Q100 98 124 100L90 54Z", wine); c.shape("M74 60L52 90Q68 86 80 68Q92 86 108 90L86 60Z", gold)
        c.shape("M80 30Q46 10 2 18Q-8 34 14 46Q46 62 80 60Q114 62 146 46Q168 34 158 18Q114 10 80 30Z", red)
        c.shape("M70 34Q42 20 14 26Q14 36 28 40Q50 50 70 48ZM90 34Q118 20 146 26Q146 36 132 40Q110 50 90 48Z", gold); c.dot(42, 34, 6, red); c.dot(118, 34, 6, red)
        c.oval(80, 42, 13, 26, red); c.dot(80, 14, 15, red); c.shape("M74 2H86L80 -9Z", gold)
        for x in [CGFloat(73), 87] { c.dot(x, 13, 5.5, 0xffffff); c.dot(x, 14, 2.8, ink) }
        c.oval(80, 46, 7, 13, 0xfff2de)
    }

    /// 10 × 6, facing right.
    static let fish: Art = { c in
        c.shape("M28 30Q12 26 4 8Q-6 30 4 52Q12 34 28 30Z", rust); c.shape("M44 12Q54 -6 72 6L66 16Z", rust)
        c.oval(60, 30, 39, 21, orange); c.shape("M40 13Q50 30 40 47L52 50Q62 30 52 10Z", 0xfff2de); c.dot(82, 25, 5, 0xffffff); c.dot(83.5, 25, 2.8, ink); c.line("M90 36Q86 40 82 38", wine, 3)
    }

    /// 7 × 7, a maple leaf.
    static func maple(_ hex: UInt32) -> Art {
        { c in
            c.line("M35 40V68", bark, 4)
            let leaf = SVGPath.cached("M35 2L42 15L52 11L49 28L64 21L61 32L69 37L52 48L54 55L35 52L16 55L18 48L1 37L9 32L6 21L21 28L18 11L28 15Z")
            c.fill(leaf, with: .color(Color(hex: hex))); c.stroke(leaf, with: .color(Color(hex: hex)), style: StrokeStyle(lineWidth: 4, lineJoin: .round))
            var v = c; v.opacity = 0.35; v.line("M35 52V16M35 46L16 30M35 46L54 30", bark, 2.5)
        }
    }

    /// A heap of leaves standing on `ground`; `shake` slides its top.
    static func heap(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, wide: CGFloat, tall: CGFloat, seed: Int, shake: CGFloat) {
        var c = ctx
        c.translateBy(x: x, y: ground)
        c.fill(Path { p in
            p.move(to: CGPoint(x: -wide, y: 0)); p.addCurve(to: CGPoint(x: wide, y: 0), control1: CGPoint(x: -wide * 0.8 + shake, y: -tall * 1.33), control2: CGPoint(x: wide * 0.8 + shake, y: -tall * 1.33)); p.closeSubpath()
        }, with: .color(Color(hex: 0xc9651a)))
        let colors: [UInt32] = [orange, red, gold, 0xe07a22, 0xf3ae45, 0xffd569], count = Int(wide * 0.9)
        for i in 0..<count {
            // Spread evenly without a grid, the lowest last so they lie in front.
            let k = Double(i) / Double(count), up = 1 - k, a = (Double(i + seed) * 0.618).truncatingRemainder(dividingBy: 1) * 2 - 1
            var l = c
            l.translateBy(x: CGFloat(a * (1 - up * up).squareRoot() * 0.92) * wide + shake * up, y: -CGFloat(up) * tall * 0.92 - 2)
            l.rotate(by: .degrees(Double((i * 53 + seed * 17) % 150) - 75)); l.scaleBy(x: 0.72, y: 0.72)
            fallen(l, colors[(i * 7 + seed) % 6])
        }
    }

    /// The swimming ring about the mascot's middle, in its box.
    static func ring(_ ctx: GraphicsContext, top: CGFloat) {
        let tube = Path(roundedRect: CGRect(x: 14, y: top, width: 172, height: 27), cornerRadius: 13.5, style: .continuous)
        ctx.fill(tube, with: .color(.white))
        var c = ctx
        c.clip(to: tube)
        for x in stride(from: CGFloat(26), to: 190, by: 50) { c.fill(Path { $0.addLines([CGPoint(x: x, y: top), CGPoint(x: x + 24, y: top), CGPoint(x: x + 18, y: top + 27), CGPoint(x: x - 6, y: top + 27)]) }, with: .color(Color(hex: 0xff6b6b))) }
        c.fill(Path(CGRect(x: 0, y: top + 20, width: 200, height: 8)), with: .color(Color(hex: 0x8a1f2b).opacity(0.18)))
    }

    /// A beach ball about the origin.
    static func beachBall(_ ctx: GraphicsContext, r: CGFloat) {
        let round = Path(ellipseIn: CGRect(x: -r, y: -r, width: r * 2, height: r * 2))
        ctx.fill(round, with: .color(.white))
        var c = ctx
        c.clip(to: round)
        for (i, hex) in [UInt32(0x1cb0f6), gold, 0xff6b6b].enumerated() {
            let a = Double(i) * 2 * .pi / 3
            c.fill(Path { p in p.move(to: .zero); p.addArc(center: .zero, radius: r * 1.1, startAngle: .radians(a), endAngle: .radians(a + 1.05), clockwise: false); p.closeSubpath() }, with: .color(Color(hex: hex)))
        }
        ctx.dot(0, 0, r * 0.2, 0xffffff)
    }

    // MARK: On the green button, where a cell is 2 points

    /// 5 × 5, 3 × 3.
    static let bloom: Art = { c in blossom(c, 25, 25, 27, 0xff9dbb, heart: gold) }
    static let bud: Art = { c in blossom(c, 15, 15, 17, 0xffc4d6, heart: gold) }
    /// 5 × 4, its wings open or shut.
    static func butterfly(open: Bool) -> Art {
        { c in
            let w = c.about(25, 20, sx: open ? 1 : 0.5)
            w.oval(11, 12, 14, 12, gold); w.oval(39, 12, 14, 12, gold); w.oval(14, 31, 10, 9, orange); w.oval(36, 31, 10, 9, orange); w.dot(10, 11, 4.5, 0xfff2de); w.dot(40, 11, 4.5, 0xfff2de)
            c.box(22, 6, 6, 32, 3, ink)
        }
    }
    /// 11 × 5.
    static let crab: Art = { c in
        c.line("M26 26Q10 24 10 10M84 26Q100 24 100 10M30 40L20 50M42 43L38 52M80 40L90 50M68 43L72 52", red, 6)
        c.shape("M10 14Q-6 6 6 -6L10 4L18 -5Q26 8 10 14ZM100 14Q116 6 104 -6L100 4L92 -5Q84 8 100 14Z", red)
        c.line("M44 18V8M66 18V8", red, 4); c.oval(55, 30, 32, 17, red); c.dot(44, 6, 6, 0xffffff); c.dot(66, 6, 6, 0xffffff); c.dot(45, 6, 3, ink); c.dot(65, 6, 3, ink); c.line("M47 33Q55 39 63 33", wine, 3.5)
    }
    /// 7 × 6.
    static let mushroom: Art = { c in
        c.shape("M24 28H46Q46 48 50 60H20Q24 48 24 28Z", 0xfbf0d2); c.shape("M0 32Q2 0 35 0Q68 0 70 32Q35 42 0 32Z", red); c.dot(20, 18, 6, 0xffffff); c.dot(42, 12, 5, 0xffffff); c.dot(55, 25, 5, 0xffffff)
    }
    /// 8 × 7, facing left.
    static let robin: Art = { c in
        c.shape("M56 40L82 34L78 48L56 56Z", bark); c.line("M34 60V72M46 60V72", orange, 4)
        c.oval(38, 36, 28, 27, 0x9a6a44); c.shape("M14 24Q8 58 34 62Q50 54 44 34Q34 16 14 24Z", red); c.shape("M8 22L-4 28L10 32Z", gold); c.dot(24, 20, 4, ink); c.oval(54, 40, 11, 15, bark)
    }
    /// 12 × 8.
    static let bamboo: Art = { c in
        c.shape("M118 2Q70 4 40 40Q88 40 118 2Z", leafy); c.shape("M118 2Q62 22 40 40Q88 40 118 2Z", forest); c.shape("M4 52Q50 30 110 62Q56 84 4 52Z", 0x7dc46c); c.shape("M4 52Q60 54 110 62Q56 84 4 52Z", leafy)
    }
    /// 8 × 7, the rabbit's face; `wink` folds an ear.
    static func bunny(fold: Bool) -> Art {
        { c in
            for (x, turn) in [(CGFloat(24), -8.0), (56, fold ? 50 : 8)] { let e = c.about(x, 30, turn: turn); e.oval(x, 10, 9, 22, snow); e.oval(x, 11, 4, 15, 0xffa9bb) }
            ball(c, 40, 46, 27); c.dot(29, 44, 4, ink); c.dot(51, 44, 4, ink); c.oval(40, 51, 4, 3, 0xff8fa5); c.dot(20, 53, 5, 0xffc4cf); c.dot(60, 53, 5, 0xffc4cf)
        }
    }
    /// 3 × 3.
    static func twinkle(_ big: Bool) -> Art { { c in c.fill(Sparkle().path(in: CGRect(x: big ? -4 : 5, y: big ? -4 : 5, width: big ? 38 : 20, height: big ? 38 : 20)), with: .color(Color(hex: gold))) } }
    /// 11 × 7 (and larger on the app icon), a Santa hat.
    static let santa: Art = { c in
        c.shape("M8 54Q14 4 56 0Q96 0 104 40L84 46V54Z", red); c.shape("M66 1Q96 6 104 40L84 46V54H68Q76 24 66 1Z", wine)
        ball(c, 97, 40, 12); c.box(0, 48, 92, 21, 10, snow); c.box(6, 60, 80, 9, 4.5, frost)
    }

    /// What lies along the top of the button and runs down a little: `drips` are how far, every 26 points.
    static func icing(_ ctx: GraphicsContext, _ w: CGFloat, above: CGFloat, drips: [CGFloat], corner: (CGFloat) -> CGFloat, _ hex: UInt32, under: UInt32) {
        func depth(_ x: CGFloat) -> CGFloat {
            let k = x / 9, i = Int(k), p = k - CGFloat(i), q = p * p * (3 - 2 * p)
            return drips[i % drips.count] * (1 - q) + drips[(i + 1) % drips.count] * q
        }
        // Cut to the button's own outline, a little taller, so that it wraps the corners with no green outside it.
        var c = ctx
        c.clip(to: Path(roundedRect: CGRect(x: 0, y: -above, width: w, height: 80), cornerRadius: 16, style: .continuous))
        func lay(_ more: CGFloat, _ hex: UInt32) {
            var p = Path()
            p.move(to: CGPoint(x: 0, y: -above))
            for x in stride(from: CGFloat(0), to: w, by: 1.5) + [w] { p.addLine(to: CGPoint(x: x, y: corner(x) * 0.8 + depth(x) + more)) }
            p.addLine(to: CGPoint(x: w, y: -above))
            p.closeSubpath()
            c.fill(p, with: .color(Color(hex: hex)))
        }
        lay(1.8, under); lay(0, hex)
    }
}
