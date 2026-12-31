import SwiftUI

/// Explore's mountains, lakes and plains: the fourth set.
extension ExploreArt {
    func drawLandscapes(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let rock: UInt32 = 0x8ea3b0, rockShade: UInt32 = 0x677d8b, snow: UInt32 = 0xffffff, snowShade: UInt32 = 0xd3e0e8, water: UInt32 = 0x4db3d8, waterShade: UInt32 = 0x2f8db4, foam: UInt32 = 0xc6ebfa, mist: UInt32 = 0xe8f1f5, grass: UInt32 = 0x9ccb5d, grassShade: UInt32 = 0x78a843, dark: UInt32 = 0x4b3a2c
        func fir(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat) { c.box(x - 1.2, y - 3, 2.4, 4, 0.5, Self.bark); for k in 0..<3 { let t = y - 2 - CGFloat(k) * h * 0.27, w = h * (0.34 - CGFloat(k) * 0.07); c.shape("M\(x) \(t - h * 0.42)L\(x + w) \(t)H\(x - w)Z", k == 1 ? Self.pine : Self.pineShade) } }
        /// A lake seen across its far shore.
        func lake(_ lit: UInt32, _ shade: UInt32, top: CGFloat = 60) { solid("M2 \(top + 8)Q10 \(top) 48 \(top)Q86 \(top) 94 \(top + 8)Q92 88 48 88Q4 88 2 \(top + 8)Z", lit, shade, dx: 0, dy: 5); c.line("M18 \(top + 10)H34M52 \(top + 8)H74M36 \(top + 17)H58", foam, 2.2) }
        func flags(_ a: CGPoint, _ b: CGPoint, sag: CGFloat) {
            c.line("M\(a.x) \(a.y)Q\((a.x + b.x) / 2) \((a.y + b.y) / 2 + sag * 2) \(b.x) \(b.y)", dark, 1.2)
            for k in 0..<9 { let t = (CGFloat(k) + 0.5) / 9, x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t + sag * 4 * t * (1 - t); c.box(x - 3, y, 6, 6.5, 0.5, [0x3f8fd8, 0xffffff, 0xe5493d, 0x4fae57, 0xffc83d][k % 5]) }
        }

        switch self {
        case .yamdrok:
            solid("M0 60L18 30L34 44L52 16L70 40L82 30L96 58V70H0Z", 0xb99b72, 0x90744f, dx: 7, dy: 2); solid("M52 16L63 31L57 29L52 34L47 29L42 32Z", snow, snowShade, dx: 3)
            solid("M0 58Q30 48 48 56Q70 48 96 58V88H0Z", 0xc9ad7e, 0x9f8357, dx: 0, dy: 3)
            // Its arms wind between the slopes.
            solid("M60 54Q84 56 72 62Q50 66 66 72Q96 76 84 88H14Q0 80 22 74Q44 68 28 62Q22 56 60 54Z", 0x2fc3cc, 0x1a98a6, dx: 0, dy: 3); c.line("M40 59H58M30 79H52M58 82H74", 0xb5f0ef, 2.2); c.shape("M74 66Q88 60 96 64V72Q84 72 74 66ZM0 64Q14 60 20 66Q10 72 0 72Z", 0xb5966a)

        case .namtso:
            solid("M0 58L14 32L26 44L42 14L56 36L66 26L82 44L96 34V62H0Z", rock, rockShade, dx: 7, dy: 2); solid("M42 14L56 36L49 33L43 40L37 33L31 35ZM14 32L22 40L15 40L8 43ZM66 26L76 37L68 36L61 40L58 34Z", snow, snowShade, dx: 3)
            lake(0x2f8fdc, 0x1c69ae, top: 54); c.line("M6 88V40M90 88V44", 0xb07a45, 3); flags(CGPoint(x: 6, y: 42), CGPoint(x: 90, y: 46), sag: 13)

        case .kailash:
            solid("M0 88L12 66L30 58L66 58L84 66L96 88Z", 0xa98a63, 0x80643f, dx: 6, dy: 2)
            // The four-sided dome, its snow in steps.
            solid("M16 70L28 34Q34 14 48 8Q62 14 68 34L80 70Z", 0x6d7b8a, 0x4b5866, dx: 14, dy: 0); solid("M28 34Q34 14 48 8Q62 14 68 34L62 32L56 38L48 31L40 38L34 32Z", snow, snowShade, dx: 8)
            c.line("M27 44L44 41M52 43L69 42M24 53L42 50M54 52L72 51M21 62L40 59M56 61L75 60", snow, 3); c.line("M48 34V62", 0x4b5866, 2.6); flags(CGPoint(x: 8, y: 68), CGPoint(x: 88, y: 68), sag: 7)

        case .kawagarbo:
            solid("M0 74L16 38L28 52L36 40L58 6L74 34L82 28L96 62V80H0Z", rock, rockShade, dx: 10, dy: 2); solid("M58 6L74 34L68 32L64 44L57 34L50 46L46 36L40 44L36 40ZM16 38L26 50L18 49L12 54L9 53ZM82 28L92 52L84 46L78 50L75 36Z", snow, snowShade, dx: 5)
            c.line("M58 34L54 54L60 66", snow, 5); c.oval(24, 66, 22, 4.5, mist); c.oval(70, 62, 22, 4.5, mist)
            solid("M0 88V76Q24 66 48 74Q74 66 96 76V88Z", Self.pine, Self.pineShade, dx: 0, dy: 4); for (x, h) in [(10, 18), (22, 22), (76, 22), (88, 18)] as [(CGFloat, CGFloat)] { fir(x, 86, h) }
            c.solid("M42 86V78H54V86Z", snow, snowShade, dx: 3, dy: 0); c.solid("M43 78Q42 70 48 69Q54 70 53 78Z", snow, snowShade, dx: 2); c.line("M48 69V60", Self.gold, 2.6)

        case .emei:
            solid("M2 88Q6 62 22 60L30 48H66L74 60Q90 62 94 88Z", Self.pine, Self.pineShade, dx: 7, dy: 2); c.oval(20, 78, 20, 5, mist); c.oval(76, 74, 20, 5, mist)
            c.box(32, 42, 32, 7, 1, Self.marbleShade); c.box(32, 42, 32, 4, 1, Self.marble)
            // Samantabhadra on elephants, all gold.
            solid("M34 42V30Q36 24 48 24Q60 24 62 30V42H56V36H40V42Z", 0xfff3d6, 0xd9c08c, dx: 4); c.line("M35 30Q30 34 31 40", 0xfff3d6, 3); c.line("M61 30Q66 34 65 40", 0xd9c08c, 3)
            solid("M40 25Q40 14 48 13Q56 14 56 25Z", Self.gold, Self.goldShade); ball(48, 9.5, 4.5, Self.gold, Self.goldShade); c.line("M42 5L48 1L54 5", Self.goldShade, 2.4); c.line("M44 20H52", 0xfff0b8, 2)
            for (x, h) in [(12, 20), (26, 16), (70, 18), (84, 20)] as [(CGFloat, CGFloat)] { fir(x, 86, h) }
            ball(48, 78, 8, 0x9a7a5c, 0x6f5540); ball(48, 68, 6.5, 0x9a7a5c, 0x6f5540); c.oval(48, 69.5, 4.4, 4, 0xf2c6a6); c.dot(46.4, 68.5, 1, dark); c.dot(49.6, 68.5, 1, dark)

        case .lushan:
            solid("M4 88V36Q10 14 30 12L40 20V88Z", 0x6f9a84, 0x4a7360, dx: 6, dy: 2); solid("M56 88V20L66 8Q88 12 92 38V88Z", 0x6f9a84, 0x4a7360, dx: 6, dy: 2); c.shape("M36 24H60V88H36Z", 0x3f6655)
            c.shape("M42 22H54L58 80H38Z", foam); c.line("M45 24L43 78M51 24L53 78", snow, 3); c.line("M48 24V78", 0x8fcfe8, 1.8); for (x, y, r) in [(14, 22, 6), (26, 13, 7), (70, 11, 7), (84, 24, 7), (10, 44, 4), (88, 48, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            for (x, y, rx, ry) in [(16, 52, 18, 5), (82, 58, 17, 5), (48, 84, 34, 5)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.oval(x, y, rx, ry, mist) }; c.oval(48, 80, 14, 4, snow)

        case .wuyi:
            let red: UInt32 = 0xc7835c, redShade: UInt32 = 0x9a5b3a
            solid("M2 72V40Q8 24 22 26Q34 28 36 44V72Z", red, redShade); solid("M32 74V26Q38 6 54 8Q68 10 70 30V74Z", red, redShade, dx: 7); solid("M66 72V46Q72 32 84 34Q94 38 94 50V72Z", red, redShade)
            c.line("M12 38V62M22 34V60M42 22V60M52 18V62M60 24V60M76 46V64M85 44V64", redShade, 2); for (x, y, r) in [(12, 28, 6), (24, 26, 6), (46, 9, 6), (58, 9, 6), (76, 35, 5), (87, 36, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            solid("M0 70Q48 60 96 70V88H0Z", 0x46b59a, 0x2d8d77, dx: 0, dy: 4); c.line("M8 78H22M72 76H90", foam, 2)
            // A bamboo raft.
            c.line("M28 80L70 78M27 83L71 81M28 86L70 84", 0xd9b45c, 3); c.line("M34 80L32 86M64 78L63 85", 0x9a7a35, 1.8); c.box(46, 68, 7, 12, 2, 0x2f62b5); ball(49.5, 65, 3.6, 0xfbd9b8, 0xe3b48c); c.shape("M43 64L49.500 58L56 64Z", 0xe3b670); c.line("M58 60L64 86", 0xb07a45, 2)

        case .sanqing:
            let granite: UInt32 = 0xc7b7a4, graniteShade: UInt32 = 0x988875
            solid("M4 88L10 50L16 42L24 48L28 88Z", granite, graniteShade); solid("M68 88L70 46L78 34L88 44L93 88Z", granite, graniteShade)
            // Three peaks, the middle one leaning like a rearing snake.
            solid("M34 88L36 56Q32 40 40 28Q38 14 50 6Q62 8 60 20Q54 24 56 34Q62 48 60 58L64 88Z", granite, graniteShade, dx: 7); c.line("M42 34L52 32M40 48H52M40 62L54 60M42 74H54M14 58H20M76 52H84M75 66H86", graniteShade, 1.8); c.dot(54, 13, 1.8, dark)
            for (x, y, r) in [(18, 42, 4.5), (12, 49, 3.5), (78, 34, 5), (86, 42, 4), (36, 52, 4), (60, 56, 4), (62, 74, 4), (32, 74, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            for (x, y, rx) in [(20, 82, 20), (78, 80, 18), (48, 86, 26)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, rx, 5, mist) }

        case .huashan:
            solid("M4 88L14 52Q20 40 28 46L36 88Z", 0xb9b7b2, 0x8a8883); solid("M62 88L68 46Q76 34 84 48L94 88Z", 0xb9b7b2, 0x8a8883); solid("M22 88L34 34L42 12Q50 2 58 12L66 36L78 88Z", 0xdedbd4, 0xa5a29b, dx: 9)
            c.line("M40 24L36 52M46 14L43 44M56 22L60 50M32 58L28 80M66 58L71 80", 0xa5a29b, 2)
            // Steps and a chain up the bare face.
            for k in 0..<13 { let y = 84 - CGFloat(k) * 5; c.line("M\(46 + CGFloat(k) * 0.4) \(y)H\(54 + CGFloat(k) * 0.1)", 0x7a6a58, 2) }; c.line("M44 86L49.500 22M56 86L55.500 22", Self.goldShade, 1.6)
            c.box(44, 10, 12, 7, 1, Self.red); c.solid("M40 11L50 3L60 11Z", 0x55636f, 0x3c4853, dx: 3); for (x, y, r) in [(38, 20, 4), (62, 22, 4), (20, 45, 5), (76, 42, 5), (32, 44, 3.5), (68, 50, 3.5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            c.oval(18, 84, 18, 5, mist); c.oval(80, 84, 16, 5, mist)

        case .wudalianchi:
            let lava: UInt32 = 0x5b5560, lavaShade: UInt32 = 0x3d3843
            solid("M12 62L38 22Q48 28 58 22L84 62Z", lava, lavaShade, dx: 10, dy: 0); c.oval(48, 23, 11, 3.6, 0x2a262e); c.line("M34 32L28 46M44 30L42 48M56 30L62 50", 0x7d7684, 2); solid("M4 62Q28 50 48 58Q70 50 92 62V70H4Z", Self.pine, Self.pineShade, dx: 0, dy: 3)
            solid("M0 66Q48 58 96 66V88H0Z", grass, grassShade, dx: 0, dy: 3); for (x, y, rx, ry) in [(12, 70, 9, 3), (30, 73, 12, 3.6), (54, 76, 14, 4.2), (80, 72, 12, 3.4), (76, 83, 16, 4)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.oval(x, y + 1, rx, ry, waterShade); c.oval(x, y, rx, ry, water); c.line("M\(x - rx * 0.4) \(y)H\(x + rx * 0.2)", foam, 1.6) }; c.line("M20 71L22 72M41 74L44 75M66 75L69 74", water, 3)
            for (x, y) in [(10, 82), (18, 86), (34, 84), (44, 87), (26, 80)] as [(CGFloat, CGFloat)] { ball(x, y, 3.6, lava, lavaShade) }

        case .mohe:
            // A night of green light over the snow.
            solid("M6 88V22Q6 4 24 4H72Q90 4 90 22V88Z", 0x23355e, 0x182746, dx: 0, dy: 3); for (x, y) in [(16, 16), (30, 10), (80, 14), (70, 24), (22, 34), (52, 9)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.3, 0xffffff) }
            var a = c; a.opacity = 0.75; a.shape("M8 46Q22 20 38 32Q54 44 66 22Q76 10 88 20V38Q76 30 68 42Q54 62 38 50Q24 42 8 64Z", 0x4fe0a0); a.shape("M12 40Q24 18 38 28Q54 38 68 16L70 24Q56 48 38 36Q26 28 12 48Z", 0xb8f7cf); a.shape("M8 62Q26 44 40 54Q56 62 70 44L88 38V46L70 54Q56 70 40 60Q26 54 8 70Z", 0x8b7ae0)
            solid("M6 74Q30 64 50 72Q72 64 90 74V88H6Z", snow, snowShade, dx: 0, dy: 3); for (x, h) in [(14, 22), (24, 28), (82, 26)] as [(CGFloat, CGFloat)] { fir(x, 80, h); c.shape("M\(x) \(80 - h)L\(x + h * 0.14) \(80 - h * 0.76)H\(x - h * 0.14)Z", snow) }
            c.box(44, 68, 24, 14, 1, 0x8a5a35); c.line("M44 73H68M44 78H68", 0x6a4226, 1.4); c.box(52, 71, 7, 7, 1, 0xffd45e); c.solid("M38 70L56 56L74 70Z", snow, snowShade, dx: 4); c.line("M64 60V54", 0x8a5a35, 4)

        case .hulunbuir:
            solid("M0 62Q24 46 50 56Q76 44 96 58V88H0Z", 0x86c24f, 0x67a03a, dx: 0, dy: 3); solid("M0 72Q40 58 96 72V88H0Z", grass, grassShade, dx: 0, dy: 3)
            c.line("M50 56Q30 62 54 67Q80 72 44 78Q24 82 36 88", waterShade, 6.5); c.line("M50 55.500Q30 61.500 54 66.500Q80 71.500 44 77.500Q24 81.500 36 88", water, 4.5)
            for (x, y, k) in [(18, 60, 0.8), (76, 58, 1)] as [(CGFloat, CGFloat, CGFloat)] { var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k); b.solid("M-13 2V-9H13V2Z", snow, snowShade, dx: 4, dy: 0); b.solid("M-15 -8Q-8 -19 0 -20Q8 -19 15 -8Z", snow, snowShade, dx: 4); b.line("M-13 -7H13", 0x3f8fd8, 2.2); b.box(-3, -5, 6, 7, 0.5, Self.red) }
            for (x, y) in [(66, 80), (76, 84), (86, 79), (14, 76), (22, 81), (8, 83)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4.6, 3.2, snow); c.dot(x - 4.5, y - 1, 1.8, dark); c.line("M\(x - 2) \(y + 2)V\(y + 5)M\(x + 2) \(y + 2)V\(y + 5)", dark, 1.2) }
            for (x, y, r) in [(28, 26, 8), (38, 22, 10), (50, 27, 8), (74, 20, 6), (82, 18, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, snow, snowShade) }

        case .poplars:
            let gold: UInt32 = 0xffbf2b, goldShade: UInt32 = 0xdd8d12
            solid("M0 80Q30 70 52 78Q76 70 96 80V88H0Z", 0xeccb8a, 0xc9a35c, dx: 0, dy: 3); solid("M10 84Q48 78 86 84Q70 90 48 90Q26 90 10 84Z", water, waterShade, dx: 0, dy: 2)
            c.line("M30 82Q34 66 26 52M29 64L40 50M28 58L18 46", Self.bark, 5); c.line("M70 80Q66 66 72 54M69 66L60 54", Self.bark, 4.4)
            for (x, y, r) in [(20, 40, 13), (38, 42, 13), (28, 26, 15), (42, 28, 10), (14, 28, 9)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, gold, goldShade) }; for (x, y, r) in [(62, 48, 10), (80, 48, 11), (71, 36, 13)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0xffae22, 0xd87c0c) }
            for (x, y) in [(24, 22), (34, 32), (18, 38), (42, 44), (70, 34), (80, 46), (64, 48)] as [(CGFloat, CGFloat)] { c.oval(x, y, 3.4, 2, 0xffe07a) }; for (x, y) in [(46, 74), (54, 66), (14, 74), (84, 72)] as [(CGFloat, CGFloat)] { c.oval(x, y, 2.2, 1.4, gold) }; c.line("M34 85H48M58 86H68", foam, 1.8)

        case .kanas:
            solid("M0 60L20 26L34 42L48 20L64 40L78 24L96 58Z", rock, rockShade, dx: 7, dy: 0); solid("M20 26L29 37L21 36L14 39ZM48 20L58 32L50 31L44 36L40 32ZM78 24L87 39L79 36L71 38L69 35Z", snow, snowShade, dx: 3)
            solid("M0 66Q12 44 30 52L38 66ZM58 66Q74 42 96 54V66Z", Self.pine, Self.pineShade, dx: 3); lake(0x35c0b4, 0x1f968d, top: 58)
            for (x, y, h, warm) in [(8, 72, 24, false), (18, 76, 26, true), (30, 70, 18, false), (90, 74, 26, false), (80, 78, 26, true), (70, 70, 18, false)] as [(CGFloat, CGFloat, CGFloat, Bool)] { if warm { c.box(x - 1.2, y - 3, 2.4, 4, 0.5, Self.bark); c.solid("M\(x) \(y - h)Q\(x + 9) \(y - 8) \(x) \(y - 2)Q\(x - 9) \(y - 8) \(x) \(y - h)Z", 0xffbf2b, 0xdd8d12, dx: 2) } else { fir(x, y, h) } }
            // What the stories say swims here.
            c.line("M42 80Q46 68 52 80M55 81Q59 72 64 81", 0x1b6f69, 4)

        case .tianshanLake:
            solid("M0 62L26 34L38 44L52 6L68 36L78 30L96 60Z", rock, rockShade, dx: 9, dy: 0); solid("M52 6L68 36L61 32L55 42L49 32L43 36ZM26 34L34 42L26 41L19 43ZM78 30L87 45L79 41L72 43L71 34Z", snow, snowShade, dx: 5)
            solid("M0 70V56Q14 48 24 56L36 70ZM96 70V54Q80 48 72 56L62 70Z", Self.pine, Self.pineShade, dx: 3); lake(0x3a9be0, 0x2472b2, top: 60); for (x, y, h) in [(6, 72, 26), (15, 76, 24), (25, 70, 20), (90, 72, 26), (81, 76, 24), (71, 70, 20)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, h) }
            solid("M36 78H62L57 85H41Z", snow, snowShade, dx: 3, dy: 0); c.box(42, 72, 13, 6, 1, Self.red); c.line("M45 74.500H52", 0xffe6a0, 1.6)

        case .flamingMountains:
            let flame: UInt32 = 0xe8603a, flameShade: UInt32 = 0xb03c20
            ball(76, 18, 12, 0xffc83d, 0xf09a20)
            solid("M0 82V50Q6 34 12 44Q18 20 28 36Q34 12 46 30Q54 8 62 32Q72 22 78 42Q88 32 96 54V82Z", flame, flameShade, dx: 5, dy: 3)
            c.line("M12 46Q8 62 14 80M28 38Q22 58 28 80M46 32Q40 54 44 80M62 34Q58 56 62 80M78 44Q74 62 80 80", flameShade, 3); c.line("M20 50Q16 64 20 78M37 44Q32 62 36 78M54 40Q50 60 53 78M70 48Q67 64 71 78M88 56Q85 68 89 78", 0xffa164, 2.6)
            solid("M0 80Q48 72 96 80V88H0Z", 0xf0c47c, 0xcc9a4e, dx: 0, dy: 3); c.line("M6 26Q2 20 6 14Q10 8 6 2M20 20Q16 14 20 8M54 14Q50 9 54 4", 0xffb27a, 2.6)

        case .huanglong:
            solid("M0 46L22 14L36 30L50 8L70 32L80 22L96 46V60H0Z", rock, rockShade, dx: 7, dy: 2); solid("M50 8L62 23L54 21L48 27L42 20ZM22 14L31 25L23 24L15 27Z", snow, snowShade, dx: 3); solid("M0 56Q20 40 40 50Q66 38 96 54V88H0Z", Self.pine, Self.pineShade, dx: 0, dy: 3)
            // Pools in steps, rimmed in yellow stone.
            for (x, y, rx, ry, a) in [(50, 54, 13, 4, 0x6fd6e8), (38, 61, 16, 5, 0x43bfe0), (62, 63, 15, 5, 0x55d0c0), (48, 71, 21, 6, 0x35aedb), (26, 77, 18, 6, 0x5fd2dc), (72, 78, 20, 6.5, 0x43bfe0)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] { c.oval(x, y + 3, rx + 2.5, ry + 2, 0xcf9d3c); c.oval(x, y + 1, rx + 2.5, ry + 1.6, 0xf6d27a); c.oval(x, y, rx, ry, a); c.line("M\(x - rx * 0.5) \(y - 0.5)H\(x)", 0xdff8fb, 1.6) }
            for (x, y, h) in [(8, 70, 24), (18, 62, 18), (88, 68, 24), (80, 60, 18)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, h) }

        case .tidalBore:
            solid("M0 76V56Q18 46 26 30Q36 12 58 14Q76 16 78 30Q66 24 58 32Q50 44 60 56Q74 66 96 62V88H0Z", water, waterShade, dx: 3, dy: 5)
            c.line("M10 62Q26 54 33 38Q40 24 56 22M20 70Q38 60 43 44Q47 34 55 30M34 76Q50 68 52 54", 0x93d8ef, 3); for (x, y, r) in [(58, 14, 7), (68, 17, 7), (76, 24, 7), (80, 33, 5), (48, 14, 5), (72, 34, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, snow, snowShade) }
            c.dot(88, 26, 2, foam); c.dot(86, 42, 2.4, foam); c.dot(66, 5, 2, foam); c.dot(82, 12, 1.8, foam); solid("M0 80Q12 74 24 80Q36 74 48 80Q60 74 72 80Q84 74 96 80V88H0Z", 0x3b9ec4, waterShade, dx: 0, dy: 3); c.line("M10 85H24M52 84H70", foam, 1.8)
            c.box(80, 56, 12, 9, 0, 0xb0442f); c.solid("M76 58L86 49L96 58Z", 0x55636f, 0x3c4853, dx: 3); c.box(78, 65, 18, 5, 0, 0xb8b4a8)
        default: break
        }
    }
}
