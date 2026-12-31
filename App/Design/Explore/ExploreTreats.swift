import SwiftUI

/// Explore's further dishes, instruments and crafts, and animals: the eleventh set.
extension ExploreArt {
    func drawTreats(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 1.7) { c.dot(x, y, r, dark); c.dot(x - r * 0.3, y - r * 0.35, r * 0.35, 0xffffff) }
        func legs(_ xs: [CGFloat], _ y: CGFloat, _ h: CGFloat, _ w: CGFloat, _ color: UInt32) { for x in xs { c.line("M\(x) \(y)V\(y + h)", color, w) } }
        func ground(_ lit: UInt32 = 0x9ccb5d, _ shade: UInt32 = 0x78a843) { c.oval(48, 85, 45, 5, shade); c.oval(48, 83.4, 45, 5, lit) }
        func plate(_ lit: UInt32 = 0xfafbfb, _ shade: UInt32 = 0xd3dade) { c.oval(48, 76, 46, 12, shade); c.oval(48, 73, 46, 12, lit); c.oval(48, 73, 36, 8.4, shade) }
        func bowl(_ lit: UInt32, _ shade: UInt32, _ soup: UInt32) { solid("M4 50H92Q90 74 70 84H26Q6 74 4 50Z", lit, shade, dx: 8, dy: 2); c.box(32, 83, 32, 5, 2, shade); c.oval(48, 50, 44, 13, shade); c.oval(48, 50, 41, 11, soup) }
        func steam(_ xs: [CGFloat], _ y: CGFloat) { for x in xs { c.line("M\(x) \(y)Q\(x - 5) \(y - 6) \(x) \(y - 11)Q\(x + 5) \(y - 16) \(x) \(y - 22)", 0xc9d3d8, 2.4) } }
        func scallion(_ at: [(CGFloat, CGFloat)]) { for (x, y) in at { c.dot(x, y, 2.2, 0x4f9a3c); c.dot(x, y, 0.9, 0xc4e59a) } }
        let white: UInt32 = 0xfafbfb, whiteShade: UInt32 = 0xd3dade, dark: UInt32 = 0x2a2320, water: UInt32 = 0x4fb4dc, waterShade: UInt32 = 0x2f8dba, foam: UInt32 = 0xd2f1fb, woodShade: UInt32 = 0x854c22, skin: UInt32 = 0xf4d3a4, chilli: UInt32 = 0xd8301f

        switch self {
        case .guobaorou:
            plate(); for (x, y, r) in [(22, 64, -14), (44, 68, 6), (68, 65, 16), (32, 52, 10), (56, 53, -12), (45, 40, 4)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: r); g.box(x - 14, y - 7, 29, 16, 7, 0xb5651a); g.box(x - 14, y - 8, 27, 14, 7, 0xefa337); g.line("M\(x - 8) \(y - 4)Q\(x) \(y - 7) \(x + 6) \(y - 4)", 0xffd98a, 2.2) }
            c.line("M30 40L44 34M50 46L64 40M20 56L30 52M62 60L74 54", 0xf0702a, 2.2); c.line("M38 32L52 38M58 48L68 46M36 60L48 58", 0x5fae46, 2); c.line("M48 30L58 36M26 46L36 44", 0xfff4d4, 2)

        case .squirrelFish:
            plate(); solid("M14 62Q10 40 22 26Q30 20 32 28Q34 42 44 48H66Q78 50 80 62Q66 74 44 74Q22 74 14 62Z", 0xf08a2c, 0xb95a14, dx: 4, dy: 3)
            // Cut so that the flesh stands up like a squirrel's fur.
            for (x, y) in [(20, 40), (28, 40), (20, 52), (30, 54), (40, 56), (50, 56), (60, 57), (26, 64), (37, 66), (48, 67), (59, 67), (69, 63)] as [(CGFloat, CGFloat)] { c.shape("M\(x - 5) \(y + 4)L\(x - 3) \(y - 5)L\(x) \(y + 1)L\(x + 3) \(y - 6)L\(x + 5) \(y + 4)Z", 0xffc766) }; solid("M66 52Q76 42 88 52Q94 60 88 66Q76 72 68 64Z", 0xf08a2c, 0xb95a14, dx: 3); eye(82, 55, 2.2); c.line("M91 60L84 62", 0x8a3e0c, 1.8)
            c.line("M22 34Q34 52 52 54Q64 54 72 60M22 60Q36 62 56 64", 0xdb2f1c, 3.2); for (x, y) in [(30, 48), (46, 60), (58, 52), (38, 72), (66, 70)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.4, 0x63b548) }; c.dot(24, 70, 2, 0xffe6a8); c.dot(52, 72, 2, 0xffe6a8)

        case .guilinNoodles:
            bowl(0xf4efe2, 0xc9c0a8, 0xb9773a); c.line("M4 58H92", 0x3f8fd0, 2.4); for i in 0..<6 { let y = 44 + CGFloat(i) * 2.2; c.line("M\(14 + CGFloat(i)) \(y)Q30 \(y + 7) 48 \(y)Q64 \(y - 6) \(80 - CGFloat(i)) \(y + 2)", i % 2 == 0 ? 0xffffff : 0xe9e4d6, 3) }
            for (x, y) in [(58, 40), (68, 43), (62, 48)] as [(CGFloat, CGFloat)] { c.oval(x, y, 9, 4.4, 0x7a3f1e); c.oval(x - 0.6, y - 1, 8, 3.2, 0xa9623a) }; for (x, y) in [(26, 42), (32, 45), (24, 48), (36, 40), (30, 50)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, 0xe0a13a) }; c.line("M40 54L50 52M46 57L54 55", 0x7fae3c, 3); scallion([(44, 44), (50, 48), (40, 49), (72, 52)]); c.dot(54, 45, 2, chilli); c.dot(36, 55, 2, chilli)

        case .biangbiang:
            bowl(0x3b4a5a, 0x263340, 0x9a3a18); for (y, k) in [(42, 0xf7e6c0), (47, 0xffefcf), (52, 0xf3ddb0), (56, 0xffefcf)] as [(CGFloat, UInt32)] { c.line("M\(56 - y + 6) \(y)Q28 \(y + 6) 46 \(y)Q66 \(y - 6) \(133 - y) \(y + 1)", 0xc79f5e, 8); c.line("M\(56 - y + 6) \(y - 1)Q28 \(y + 5) 46 \(y - 1)Q66 \(y - 7) \(133 - y) \(y)", k, 6.4) }
            c.oval(48, 44, 14, 6, chilli); c.oval(47, 43, 10, 3.6, 0xf0592e); for (x, y) in [(42, 42), (50, 44), (54, 41), (46, 46)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.1, 0xffe08a) }; scallion([(30, 46), (66, 44), (60, 51), (36, 52)])
            // One belt of noodle, lifted.
            c.line("M56 40Q48 24 62 6", 0xc79f5e, 11); c.line("M55 40Q47 24 61 6", 0xffefcf, 8.6); c.line("M40 12L92 2M42 17L94 9", 0xa05a2c, 2.8)

        case .fuqi:
            plate(0xf2e4c8, 0xc9b48c); c.oval(48, 72, 35, 8, 0xc22a14); for (x, y, r, k) in [(22, 64, -16, 0x9a5a3a), (36, 62, 6, 0xd9b08a), (52, 62, -4, 0x8a4a30), (68, 64, 14, 0xe6c4a0), (30, 52, 10, 0xe6c4a0), (46, 49, -10, 0x9a5a3a), (62, 52, 8, 0xd9b08a), (46, 39, 4, 0xa9684a)] as [(CGFloat, CGFloat, Double, UInt32)] { let g = c.about(x, y, turn: r); g.oval(x, y + 1.6, 14, 7.6, 0x6d2f1c); g.oval(x, y, 14, 7, k); g.line("M\(x - 8) \(y)Q\(x) \(y - 4) \(x + 8) \(y)", 0xf4e4d0, 1.2) }
            c.line("M34 45Q46 54 62 46M24 58Q44 66 70 58", 0xe8401f, 2.6); for (x, y) in [(40, 38), (52, 44), (34, 54), (58, 56), (26, 66), (66, 68), (46, 60)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.2, 0xf0c98a) }; for (x, y) in [(50, 34), (60, 46), (30, 48), (42, 66)] as [(CGFloat, CGFloat)] { c.shape("M\(x) \(y - 4)Q\(x + 7) \(y - 5) \(x + 6) \(y)Q\(x + 5) \(y + 5) \(x) \(y + 2)Q\(x - 6) \(y + 4) \(x - 5) \(y - 1)Q\(x - 5) \(y - 5) \(x) \(y - 4)Z", 0x4f9a3c) }

        case .claypotRice:
            solid("M10 50H82Q82 78 66 86H26Q10 78 10 50Z", 0xc9a06a, 0x97703e, dx: 8, dy: 2); c.line("M14 60H78M20 74H72", 0x7a5830, 1.2); solid("M80 52H94V60H80Z", 0x8a5c34, 0x64401f, dx: 2); c.oval(46, 50, 37, 12, 0x5a3a22); c.oval(46, 49, 32, 9.4, 0xffffff); for (x, y) in [(20, 50), (28, 55), (70, 52), (62, 56), (40, 57)] as [(CGFloat, CGFloat)] { c.oval(x, y, 3, 1.4, 0xe6e0d0) }
            for (x, y) in [(26, 45), (34, 42), (32, 49), (42, 46)] as [(CGFloat, CGFloat)] { let g = c.about(x, y, turn: -18); g.oval(x, y + 1, 6, 3.6, 0x7a1f16); g.oval(x, y, 6, 3.3, 0xb93a2a); g.dot(x - 1.5, y, 0.9, 0xf4c8b0); g.dot(x + 1.8, y - 0.6, 0.9, 0xf4c8b0) }; c.oval(60, 46, 10, 5, 0xffffff); c.dot(60, 45, 3.8, 0xffb52e); c.line("M46 54Q54 48 58 54M50 57L62 54", 0x4f9a3c, 3.2); steam([28, 46, 64], 34)

        case .doubleSkin:
            bowl(0xf4f8fb, 0xb9cbd8, 0xfffdf5); c.line("M8 60Q20 68 30 60Q40 52 48 60Q56 68 66 60Q76 52 88 60", 0x3f7fc4, 2.6); c.oval(48, 50, 36, 9, 0xfff6e0); c.line("M22 48Q36 43 50 47M54 55Q66 55 74 51", 0xeadfc2, 1.6)
            for (x, y) in [(42, 46), (52, 47), (47, 50), (57, 51), (39, 51)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4, 2.8, 0x7a1f26); c.oval(x - 1, y - 1, 1.6, 0.8, 0xd0707a) }; c.line("M70 46L88 18", 0x9fb0ba, 4.4); c.line("M69 46L87 18", 0xe9eff2, 2.6); c.oval(67, 49, 6.6, 3.6, 0xc9d3d8); c.oval(26, 53, 5, 2, 0x5fae46); c.line("M22 53H30", 0x3f8a30, 0.8)

        case .donkeyBurger:
            c.oval(48, 83, 42, 5, 0xb98a58); c.oval(48, 81, 42, 5, 0xd9ae78); solid("M8 66Q6 80 22 80H76Q90 80 88 66Z", 0xe0a656, 0xa9702a, dx: 4, dy: 3); c.shape("M6 62Q16 54 30 60Q42 52 54 60Q68 53 90 62Q92 70 78 69Q64 74 50 69Q34 75 20 69Q6 71 6 62Z", 0x7a3f28); c.line("M14 63Q24 59 34 64M42 62Q52 58 62 64M68 63Q76 60 84 64", 0xb9694a, 3)
            for (x, y) in [(20, 66), (38, 67), (56, 67), (74, 66)] as [(CGFloat, CGFloat)] { c.line("M\(x - 4) \(y + 1)L\(x + 4) \(y - 1)", 0x63b548, 3) }; solid("M6 58Q8 36 34 34H64Q88 36 90 58Q48 66 6 58Z", 0xf0bd70, 0xba7e34, dx: 6, dy: 3); c.oval(34, 44, 13, 4.4, 0xc98a3e); c.oval(62, 47, 12, 4, 0xc98a3e); c.line("M18 52Q46 58 78 52", 0xd9a050, 1.4)

        case .instantMutton:
            // The copper pot with a chimney for its charcoal.
            c.oval(48, 86, 30, 3.6, 0x979fa6); solid("M36 72H60L64 86H32Z", 0xc9803a, 0x8f5420, dx: 4); solid("M10 52H86Q84 74 66 76H30Q12 74 10 52Z", 0xe0984a, 0xa3622a, dx: 8, dy: 2); c.line("M14 60H82", 0xf6c788, 1.8); c.oval(48, 52, 38, 10, 0xa3622a); c.oval(48, 51.4, 35, 8.4, 0xf4e6c8)
            solid("M38 52L42 14H54L58 52Q48 57 38 52Z", 0xe0984a, 0xa3622a, dx: 5, dy: 0); c.oval(48, 14, 6, 2.2, 0x5a2c12); c.oval(48, 14, 4, 1.3, 0xf0592e); for (x, y) in [(22, 50), (30, 55), (68, 54), (74, 49)] as [(CGFloat, CGFloat)] { c.oval(x, y, 6.6, 3, 0xd9707a); c.line("M\(x - 4) \(y)Q\(x) \(y - 2.4) \(x + 4) \(y)", white, 1.4) }; scallion([(18, 53), (60, 57), (79, 53)]); steam([24, 72], 38); c.line("M8 54Q2 56 4 63M88 54Q94 56 92 63", 0xa3622a, 3)

        case .suancaiyu:
            bowl(0xf6f1e4, 0xc9bfa2, 0xe8c94e); for (x, y, r) in [(24, 46, -14), (38, 42, 8), (54, 42, -8), (70, 46, 14), (32, 53, 6), (48, 52, -6), (64, 54, 10)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: r); g.oval(x, y + 1.4, 11, 4.8, 0xcdbb84); g.oval(x, y, 11, 4.4, 0xfffaf0); g.line("M\(x - 9) \(y + 1)Q\(x) \(y + 4) \(x + 9) \(y + 1)", 0x9aa1a4, 1.2) }
            for (x, y) in [(20, 54), (44, 58), (76, 52), (58, 47)] as [(CGFloat, CGFloat)] { c.shape("M\(x - 7) \(y)Q\(x - 2) \(y - 5) \(x + 7) \(y - 2)Q\(x + 3) \(y + 4) \(x - 7) \(y)Z", 0x9aa63a); c.line("M\(x - 5) \(y)L\(x + 5) \(y - 1)", 0xd3dc84, 1) }; for (x, y, r) in [(34, 47, 30), (52, 56, -20), (66, 48, 50), (44, 46, -40)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: r).box(x - 4, y - 1.4, 8, 2.8, 1.4, chilli) }; for (x, y) in [(28, 58), (40, 50), (60, 59), (72, 57)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.4, 0x5a7a28) }; c.line("M8 62Q48 82 88 62", 0x4f8f7a, 2.4); steam([36, 60], 32)

        case .pipa:
            // Shaped like a pear, with four strings.
            c.oval(48, 86, 22, 3.4, 0x979fa6); solid("M44 28H52L55 44Q72 54 70 70Q68 86 48 86Q28 86 26 70Q24 54 41 44Z", 0xd99a56, 0xa3642a, dx: 6); solid("M43 10H53L52 44H44Z", woodShade, 0x5a3114, dx: 3, dy: 0); c.shape("M42 10Q40 2 48 1Q56 2 54 10Z", 0xf4ead0); for y in [13, 18] as [CGFloat] { c.line("M35 \(y)H43M53 \(y)H61", dark, 2.8) }; for y in stride(from: 26, through: 44, by: 4.5) { c.box(43, y, 10, 2, 0.6, 0xf4ead0) }; for (y, w) in [(50, 7), (55, 8), (60, 9)] as [(CGFloat, CGFloat)] { c.box(48 - w, y, w * 2, 1.7, 0.6, 0x6d4020) }
            c.box(38, 73, 20, 4, 1.4, 0x5a3114); c.line("M45.6 12V74M47.2 12V74M48.8 12V74M50.4 12V74", 0xfbf3df, 0.7); c.line("M34 66Q36 60 40 60M62 66Q60 60 56 60", 0xa3642a, 1.6)

        case .erhu:
            c.oval(44, 87, 24, 3, 0x979fa6); c.line("M44 76V8", 0x5a2a1a, 4.4); c.line("M43 76V8", 0x8a4a2e, 1.6); c.line("M44 10Q42 2 34 4", 0x5a2a1a, 4.4); for y in [16, 25] as [CGFloat] { c.line("M44 \(y)H60", 0x5a2a1a, 3); c.dot(60, y, 2.6, 0x8a4a2e) }
            // A drum of snakeskin on six sides.
            solid("M30 66L36 60H52L58 66V80L52 86H36L30 80Z", 0x8a4a2e, 0x5a2a1a, dx: 4); c.shape("M34 67L38 63.6H50L54 67V79L50 82.6H38L34 79Z", 0xc9b47c); for (x, y) in [(39, 68), (45, 68), (51, 69), (36.6, 73), (42, 73), (48, 73), (39, 78), (45, 78), (51, 77)] as [(CGFloat, CGFloat)] { c.shape("M\(x - 2) \(y)L\(x) \(y - 2)L\(x + 2) \(y)L\(x) \(y + 2)Z", 0x6d5a30) }; c.line("M42.6 14V70M45.4 24V70", 0xf4ead0, 0.8)
            c.line("M22 82Q52 52 86 30", 0x8a4a2e, 3); c.line("M24 84Q54 62 84 34", 0xfbf3df, 2.4); c.dot(86, 30, 2.4, 0x5a2a1a)

        case .hulusi:
            c.oval(48, 87, 22, 3, 0x979fa6); for (x, y2, k) in [(39, 72, 0xc9a24a), (57, 72, 0xc9a24a), (48, 86, 0xe0bf6a)] as [(CGFloat, CGFloat, UInt32)] { c.line("M\(x) 40V\(y2)", 0x8a6a24, 7); c.line("M\(x - 1) 40V\(y2)", k, 4.4) }; for y in [54, 60, 66, 72, 78] as [CGFloat] { c.dot(47.4, y, 1.6, dark) }; for y in [50, 70] as [CGFloat] { c.line("M36 \(y)H60", Self.red, 2.4) }
            solid("M46 2H50L52 12Q59 16 56 23Q68 28 67 38Q65 50 48 50Q31 50 29 38Q28 28 40 23Q37 16 44 12Z", 0xe8b04a, 0xb0761c, dx: 6); c.line("M39 24Q48 28 57 24", Self.red, 2.8); c.line("M36 34Q38 29 43 28", 0xffe0a0, 2.6); c.line("M58 72Q70 74 68 80M68 80L64 88M68 80L68 89M68 80L72 88", Self.red, 1.8); c.dot(68, 80, 2.6, Self.gold)

        case .lacquer:
            // A black vase and a carved red box.
            c.oval(48, 86, 42, 3.6, 0x979fa6); solid("M52 20H72V26Q70 32 72 38Q90 50 88 66Q86 84 72 86H54Q38 84 36 66Q34 50 52 38Q54 32 52 26Z", 0x3b3230, 0x1f1918, dx: 6); c.oval(62, 20, 10, 3, 0x6d5a50); c.line("M42 50Q62 58 82 50M38 74Q62 82 86 74", Self.gold, 1.8); c.line("M46 70Q54 56 66 62Q74 66 80 56", Self.goldShade, 1.8); for (x, y) in [(52, 62), (64, 60), (74, 64)] as [(CGFloat, CGFloat)] { for k in 0..<5 { let g = c.about(x, y, turn: Double(k) * 72); g.oval(x, y - 3.4, 1.9, 2.8, 0xf0592e) }; c.dot(x, y, 1.6, Self.gold) }
            solid("M4 66H48V80Q46 86 38 86H14Q6 86 4 80Z", 0xc42a20, 0x8a1a14, dx: 5); c.oval(26, 66, 22, 7, 0x8a1a14); c.oval(26, 64, 22, 7, 0xe04a3a); c.oval(26, 64, 15, 4.4, 0xb52318); c.oval(26, 64, 6, 1.9, 0xf2806a); c.line("M7 74L12 78L17 74L22 78L27 74L32 78L37 74L42 78L46 75", 0xf2806a, 1.5)

        case .seal:
            c.shape("M6 60L74 54L92 82L18 88Z", 0xe9dfc4); c.shape("M6 58L74 52L92 80L18 86Z", 0xfffaf0); c.shape("M22 64L42 62L47 78L26 80Z", chilli); c.line("M27 67L39 66M29 71L41 70M30 75L43 74M33 65L36 77", 0xfffaf0, 1.7)
            // The stone, its lion on top and its foot still wet with red.
            solid("M54 36H78V70H54Z", 0xe6d3a4, 0xb59c62, dx: 7, dy: 0); c.box(54, 67, 24, 4.4, 0.6, chilli); c.line("M57 42Q62 50 59 60", 0xf6ecd0, 1.8); solid("M54 36Q52 22 62 20Q64 10 72 12Q82 14 80 24Q82 32 78 36Z", 0xe6d3a4, 0xb59c62, dx: 4); eye(74, 19, 1.4); c.line("M66 14Q62 18 65 23M70 26Q74 28 77 25M56 30Q60 26 64 30", 0xa3894e, 1.6); c.oval(18, 48, 15, 6, 0x2f6da8); c.oval(18, 46, 15, 6, 0xf4f8fb); c.oval(18, 46, 11, 4, chilli); c.line("M6 49Q18 56 30 49", 0x3f8fd0, 1.6)

        case .dragonDance:
            // A long paper dragon on its poles, after the pearl.
            for (x, y) in [(12, 54), (32, 44), (54, 56), (72, 40)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y)V76", 0xb98052, 2.4); c.dot(x, 68, 4, skin); solid("M\(x - 5) 72H\(x + 5)L\(x + 6) 80H\(x - 6)Z", Self.red, Self.redShade, dx: 2); c.line("M\(x - 3) 80V87M\(x + 3) 80V87", 0xf0b83f, 3); c.line("M\(x - 4) 66H\(x + 4)", Self.gold, 2) }
            c.line("M4 62Q8 48 20 44Q34 36 42 52Q50 66 60 54Q66 40 74 32", 0xb97a18, 15); c.line("M4 61Q8 47 20 43Q34 35 42 51Q50 65 60 53Q66 39 74 31", 0xffc83d, 12); for (x, y) in [(10, 50), (20, 44), (30, 43), (39, 50), (47, 58), (57, 56), (64, 45), (70, 36)] as [(CGFloat, CGFloat)] { c.dot(x, y, 3, 0xf0592e); c.dot(x, y, 1.3, 0xffe9a8) }; c.line("M4 62L0 54M4 62L0 68", 0xf0592e, 3)
            solid("M64 22Q66 10 78 10Q90 10 92 22L94 28L84 30L90 36Q78 42 70 36Q62 32 64 22Z", 0xf0592e, 0xb9321a, dx: 3); c.line("M70 11L64 2M78 10L76 0", Self.gold, 2.8); c.dot(79, 19, 4, white); c.dot(80, 19, 2, dark); c.line("M84 30L76 30", white, 2.4); c.line("M66 24L58 20M66 30L58 30M72 37L68 44", 0x4fae7a, 2.8); c.dot(91, 8, 4.6, 0xffe9a8); c.dot(90, 7, 1.6, white)

        case .tibetanOpera:
            c.shape("M0 88Q48 78 96 88Z", 0xc9b27a); solid("M48 22L78 60Q60 68 48 66Q36 68 18 60Z", 0x3b3230, 0x221c1b, dx: 5)
            solid("M32 58H64L74 86H22Z", 0x2f6fb8, 0x1f4f8a, dx: 6); c.line("M28 76H69", Self.gold, 2.4); for (x, k) in [(38, Self.red), (44, 0xffffff), (50, Self.leaf), (56, Self.gold)] as [(CGFloat, UInt32)] { c.box(x - 2.6, 62, 5.4, 18, 0, k) }; c.line("M32 60L10 46M64 60L88 44", 0x2f6fb8, 9); c.dot(9, 45, 4, skin); c.dot(89, 43, 4, skin)
            // The blue mask of the hunters, spired and bearded.
            solid("M48 0L62 20Q68 40 48 58Q28 40 34 20Z", 0x2e4fa8, 0x1e3678, dx: 5); c.line("M48 2L60 21Q65 38 48 55Q31 38 36 21Z", Self.gold, 1.8); c.shape("M37 30Q42 25 46 30Q42 34 37 30ZM50 30Q54 25 59 30Q54 34 50 30Z", white); c.dot(42, 30, 1.7, dark); c.dot(54, 30, 1.7, dark); c.line("M48 28V37", Self.gold, 2.4); c.oval(48, 42, 5, 2.4, Self.red); c.dot(48, 16, 4, Self.gold); c.dot(48, 16, 1.8, Self.red); c.shape("M40 46Q48 52 56 46L52 62L48 58L44 62Z", white); c.dot(29, 30, 3, Self.gold); c.dot(67, 30, 3, Self.gold)

        case .wingChun:
            ground(0xc9b08a, 0x9f8660)
            // The wooden man, and someone at practice.
            c.box(66, 10, 14, 76, 4, 0x7a4a22); c.box(66, 10, 10, 76, 4, 0xb07a42); c.line("M68 28L48 24M68 34L48 38M70 50L50 54M70 66L58 68L56 78", 0x7a4a22, 5); c.line("M68 27L48 23M68 33L48 37M70 49L50 53", 0xc99258, 2.6); c.box(82, 20, 6, 4, 1, 0x7a4a22); c.box(82, 62, 6, 4, 1, 0x7a4a22); c.box(87, 8, 5, 78, 1, 0x64401f)
            c.line("M22 62L12 84M30 62L40 72L36 85", 0x33302f, 8); solid("M16 34Q26 28 36 34L34 64H18Z", 0x33302f, 0x1d1b1b, dx: 4); c.line("M34 38L48 32", 0x33302f, 7); c.line("M20 40L32 48L44 44", 0x4a4644, 6); c.dot(50, 31, 3.6, skin); c.dot(46, 43, 3.6, skin); c.line("M26 36V60", white, 1.4); c.dot(26, 20, 9.4, skin); solid("M16 20Q15 9 26 9Q37 9 36 18Q28 14 24 18L19 24Z", dark, 0x15110f, dx: 0, dy: 0); eye(31, 21, 1.2); c.line("M29 25.4H33", 0xa3602f, 1.2); c.line("M8 86H16M33 86H42", 0x1d1b1b, 3)

        case .mahjong:
            c.oval(48, 82, 46, 8, 0x1f6b45); c.oval(48, 80, 46, 8, 0x2f8f5c)
            for (x, y, r) in [(20, 48, -10), (48, 40, 0), (76, 48, 10)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: r); g.box(x - 12, y - 17, 26, 38, 4, 0x24805a); g.box(x - 13, y - 18, 25, 36, 4, 0xe2dcc8); g.box(x - 13, y - 19, 24, 35, 4, 0xfffbef) }
            c.about(20, 48, turn: -10).line("M20 36V58M13 40H27V50H13Z", chilli, 2.8)
            for (dx, dy, k) in [(-6, -10, Self.tile), (4, -10, Self.tile), (-1, 0, chilli), (-6, 9, Self.leafShade), (4, 9, Self.leafShade)] as [(CGFloat, CGFloat, UInt32)] { c.dot(48 + dx, 39 + dy, 4, k); c.dot(48 + dx, 39 + dy, 1.5, 0xfffbef) }
            let g = c.about(76, 48, turn: 10); for (dx, dy) in [(-6, -10), (4, -10), (-6, 6), (4, 6)] as [(CGFloat, CGFloat)] { g.line("M\(75 + dx) \(43 + dy)V\(52 + dy)", Self.leafShade, 3.4); g.line("M\(73.4 + dx) \(47.5 + dy)H\(76.6 + dx)", 0xfffbef, 1) }; for (x, y) in [(34, 76), (62, 77)] as [(CGFloat, CGFloat)] { c.box(x - 5, y - 6, 11, 11, 2, 0xd3cdb8); c.box(x - 5, y - 6, 9.4, 9.4, 2, white); c.dot(x - 0.4, y - 1.4, 1.9, chilli) }

        case .dehua:
            // White as milk: a Guanyin of Dehua.
            c.oval(48, 86, 30, 3.6, 0x9aa6ad); for k in -3...3 { let x = 48 + CGFloat(k) * 8; c.shape("M\(x - 6) 84Q\(x - 5) 75 \(x) 71Q\(x + 5) 75 \(x + 6) 84Z", k % 2 == 0 ? 0xf4f1e8 : 0xe0dccf) }; solid("M20 76Q22 62 36 60Q34 42 40 36H56Q62 42 60 60Q74 62 76 76Q48 84 20 76Z", 0xfffdf6, 0xd6d2c2, dx: 5); c.line("M40 40Q36 56 42 66Q50 72 58 64M56 40Q60 54 54 62M26 72Q46 80 70 72M34 64Q44 70 50 68", 0xc4bfac, 1.5)
            solid("M36 40Q32 14 48 10Q64 14 60 40Q56 36 55 28H41Q40 36 36 40Z", 0xfffdf6, 0xd6d2c2, dx: 4); c.oval(48, 26, 7.4, 9.4, 0xf6f2e6); ball(48, 11, 5, 0xfffdf6, 0xd6d2c2); c.line("M43 25Q45 26.4 46.6 25M49.4 25Q51 26.4 53 25M48 26V29.4M46 32Q48 33 50 32", 0x9a937e, 1); c.line("M41 19Q48 14 55 19", 0xc4bfac, 1.4); c.line("M44 58Q48 54 53 58", 0xc4bfac, 3)

        case .siberianCrane:
            solid("M1 76Q48 68 95 76V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3); c.line("M44 58V80M54 58V80M44 80L38 82M54 80L48 82", 0xd9707a, 2.6); solid("M10 56Q22 36 44 38Q64 38 66 50Q62 64 42 64Q24 64 10 56Z", white, whiteShade, dx: 3, dy: 4); c.shape("M4 60Q14 48 28 54Q20 62 4 60Z", dark); c.line("M26 48Q38 56 54 50M22 54Q36 62 50 57", whiteShade, 1.8)
            c.line("M60 50Q74 40 66 26Q62 16 72 12", whiteShade, 8); c.line("M59 49Q73 39 65 25Q61 15 71 11", white, 6); ball(73, 12, 6, white, whiteShade); c.shape("M72 7Q80 8 80 14L73 15Z", 0xd8452e); c.line("M78 12L93 17", 0xc97a5a, 3); eye(75, 11, 1.3); c.line("M14 82V66M8 82V70M86 82V68M90 82V72", 0x7f9a3c, 2); c.line("M36 84H62", foam, 1.6)

        case .mandarinDuck:
            solid("M1 70Q48 62 95 70V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3); solid("M8 60Q12 48 30 50H56Q74 48 78 58Q76 76 48 78Q18 78 8 60Z", 0xe8c188, 0xb58a4c, dx: 3, dy: 4); c.shape("M54 52Q72 46 80 58Q78 72 62 74Q52 66 54 52Z", 0x7a3a78); c.line("M58 54Q56 64 62 73M62 53Q60 64 67 72", white, 1.8); c.shape("M4 56Q10 50 22 54L18 64Q8 64 4 56Z", 0x3f6a4a)
            // The orange sails on his back.
            c.shape("M24 54Q22 34 36 28Q48 38 46 56Z", 0xd9702a); c.shape("M27 53Q26 38 36 31Q44 40 43 55Z", 0xf5a34a); c.line("M36 30Q33 42 34 54", white, 1.4); c.shape("M44 60Q34 68 22 62Q34 56 44 60Z", 0x3f6fb8); solid("M56 36Q54 20 68 18Q82 16 86 28Q88 38 80 44L76 56Q66 60 62 50Z", 0xe88a34, 0xb55f18, dx: 2); c.shape("M50 34Q54 16 70 16Q82 16 84 24Q70 24 62 34Z", 0x2f7a5c); c.shape("M64 30Q72 22 84 25Q86 30 78 32Q66 38 58 42Q58 34 64 30Z", white); eye(78, 29, 2); c.shape("M85 29L95 33Q92 37 85 36Z", chilli); c.line("M12 80H32M54 82H76", foam, 1.6)

        case .wolf:
            ground(0xc9c05a, 0x9c9238); c.shape("M10 52Q0 60 4 78Q14 74 20 58Z", 0x7d7468); legs([24, 32, 54, 62], 60, 22, 6, 0xb0a596); solid("M12 52Q16 38 34 38H56L66 26L78 40Q74 60 60 64H26Q12 62 12 52Z", 0x9a9082, 0x6f665a, dx: 4, dy: 0); c.shape("M16 44Q36 34 60 42Q40 46 18 52Z", 0x5d554b); c.shape("M24 63Q42 56 62 62Q56 67 44 67H30Z", 0xe4dccb)
            solid("M60 14L66 22Q74 20 80 24L92 34Q94 40 86 41L78 42Q72 50 64 46Q58 36 60 26Z", 0xa99f90, 0x7a7164, dx: 2); c.shape("M71 10L76 22L67 22Z", 0x7a7164); c.shape("M61 16L65 22L61 25Z", 0x4d463d); c.shape("M76 36L90 37Q88 42 80 42Q72 50 65 46Q70 40 76 36Z", 0xe9e2d2); eye(76, 29, 1.9); c.dot(92, 35, 2.2, dark); c.line("M80 41L88 40", dark, 1.2); for x in [24, 32, 54, 62] as [CGFloat] { c.oval(x + 1.4, 82, 4.4, 2.4, 0xb0a596) }

        case .monal:
            solid("M0 88L16 74L40 80L66 70L96 84V88Z", 0x9aa38a, 0x72795f, dx: 3); c.line("M44 66L42 80M54 66L56 80", 0x8a7350, 3); c.shape("M30 54Q12 56 2 74Q18 78 38 66Z", 0x2f7fb0); c.line("M8 73L30 60M16 74L34 64", 0x5fc0d8, 1.6); solid("M26 54Q34 36 56 40Q72 44 70 58Q64 70 48 70Q32 68 26 54Z", 0x2a5a78, 0x17394f, dx: 3, dy: 3); c.shape("M28 53Q36 38 54 41Q50 54 38 60Q30 60 28 53Z", 0x3fae8a); c.line("M32 54Q40 50 50 44M36 58Q46 54 54 46", 0x8a4fc0, 2.4); c.shape("M30 55Q38 58 46 56Q42 64 34 62Z", 0xf4f1e4)
            // Copper, green and violet, as it turns.
            solid("M54 44L64 26Q70 16 80 20Q88 24 84 32L74 50Q64 56 54 44Z", 0xe0803a, 0xa8521c, dx: 2); c.shape("M66 26Q68 14 80 18Q88 24 84 31Q76 34 66 26Z", 0x2f9a64); c.oval(77, 25, 4.6, 3.4, 0x4fb4e0); eye(78, 24.6, 1.6); c.shape("M85 25L94 28Q92 33 84 31Z", 0xb9a88a); c.line("M70 18Q60 12 56 18M71 17Q63 7 57 10", 0x8a4fc0, 2.6); c.dot(56, 18, 2, 0x5fc0d8); c.dot(57, 10, 2, 0x5fc0d8)

        case .stork:
            ground(); c.line("M42 58V82M52 58V82", 0xd8452e, 3); c.line("M42 82H48M52 82H58", 0xd8452e, 2); solid("M8 52Q20 34 42 36Q62 36 64 48Q60 62 42 62Q22 62 8 52Z", white, whiteShade, dx: 3, dy: 4); c.shape("M0 56Q16 44 40 52Q28 62 12 61Q4 60 0 56Z", 0x24262b); c.line("M8 55L22 53M14 58L30 55", 0x5a6070, 1.4)
            c.line("M58 46Q68 36 64 22", whiteShade, 10); c.line("M57 45Q67 35 63 21", white, 8); ball(66, 17, 8, white, whiteShade); c.oval(69.4, 16, 3.4, 2.8, 0xd8452e); eye(69.4, 15.8, 1.7); solid("M72 13L95 20L72 21Z", 0x33363d, 0x1d1f24, dx: 0, dy: 1); c.line("M12 84Q8 76 12 70M84 84Q88 74 84 66M88 84Q94 78 92 72", 0x7f9a3c, 2.2)

        case .goldenEagle:
            solid("M2 88L14 74L34 70L54 76L70 88Z", 0x9a8f80, 0x726859, dx: 4); solid("M44 40Q30 8 2 6Q4 16 10 20Q6 22 8 28Q14 30 16 34Q14 38 20 42Q30 50 44 52Z", 0x7a4f2c, 0x523218, dx: 0, dy: 4); solid("M52 40Q66 8 94 4Q92 16 86 20Q90 22 88 28Q82 30 80 34Q82 38 76 42Q66 50 52 52Z", 0x7a4f2c, 0x523218, dx: 0, dy: 4); c.line("M12 13Q28 20 38 38M14 24Q26 30 36 42M84 12Q68 20 58 38M82 24Q70 30 60 42", 0xa9764a, 1.8)
            c.shape("M40 58H56L62 78L48 74L34 78Z", 0x523218); c.line("M40 72L48 70L56 72", 0xd9cdb4, 2.4); solid("M38 40Q38 30 48 30Q58 30 58 40Q60 58 48 66Q36 58 38 40Z", 0x7a4f2c, 0x523218, dx: 4); c.line("M44 64V70M52 64V70", 0xe8b83a, 4); solid("M39 30Q38 16 49 16Q60 16 59 28Q56 36 48 36Q40 36 39 30Z", 0xd9a04a, 0xa8702a, dx: 3); c.shape("M56 22Q66 22 64 32Q60 30 55 30Z", 0xe8b83a); c.shape("M61 23Q66 25 64 32L60 28Z", 0x3b3230); eye(53, 24, 1.8); c.line("M49 21L56 21.6", 0x523218, 1.6)

        case .sable:
            ground(0xf1f6f8, 0xc4d2d9); c.line("M4 74L92 62", 0x714425, 11); c.line("M4 72L92 60", 0x9a6238, 6.6); c.oval(20, 67, 13, 3.4, white); c.oval(78, 58, 12, 3.4, white); c.line("M22 56Q4 52 6 34Q8 26 16 28", 0x3f2a1e, 12); solid("M16 62Q14 42 34 42H56Q66 38 68 44Q74 56 66 64L62 66H56L54 60H34L32 68H24Z", 0x6a4a36, 0x46301f, dx: 3, dy: 3)
            solid("M56 40Q52 24 68 22Q82 22 88 34L92 38Q90 44 80 44Q70 50 60 48Z", 0x8a6a52, 0x64493a, dx: 3); c.oval(61, 22, 5, 6, 0x64493a); c.oval(61, 23, 2.8, 3.6, 0xd9bfa4); c.oval(76, 20, 5, 6, 0x64493a); c.oval(76, 21, 2.8, 3.6, 0xd9bfa4); c.shape("M62 46Q74 44 82 44Q74 54 64 54Z", 0xe8b06a); eye(77, 32, 2.2); c.dot(91, 37, 2.2, dark); c.line("M84 41L89 41M80 38L70 40M80 40L71 44", 0x46301f, 0.9)

        case .eldsDeer:
            ground(); legs([26, 34, 54, 62], 58, 24, 4.4, 0xa8642e); solid("M14 48Q16 36 32 36H56L66 24L76 30Q76 50 66 58H26Q14 58 14 48Z", 0xc97f42, 0x98572a, dx: 3, dy: 0); c.shape("M22 57Q42 52 64 57Q54 62 42 62H30Z", 0xf3e0c4); for (x, y) in [(24, 42), (32, 41), (40, 42), (48, 41), (28, 47), (37, 47), (45, 47)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.3, 0xf6e4c8) }; c.line("M18 39H54", 0x7a4420, 2.2); c.line("M14 44L9 52", 0x98572a, 3.6)
            solid("M64 26Q64 16 74 16L88 25Q90 31 82 32L74 32L68 40Z", 0xc97f42, 0x98572a, dx: 2); c.oval(63, 19, 5.4, 2.8, 0x98572a); eye(76, 21.4, 1.7); c.dot(88, 27, 1.7, dark)
            // The antlers sweep over its brow in one curve.
            c.line("M72 16Q78 8 88 12M72 16Q58 12 58 -0M72 16Q80 6 76 -0", 0xd9c090, 2.8); c.line("M58 2L52 4M60 7L54 10M76 2L82 0", 0xd9c090, 2)

        case .birdwing:
            c.line("M10 88Q30 74 26 60M86 88Q70 78 74 66", Self.leafShade, 2.4); for (x, y, r) in [(20, 74, 40), (80, 76, -40)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: r).oval(x, y, 11, 5, Self.leaf) }
            for s in [-1, 1] as [CGFloat] { var w = c; w.translateBy(x: 48, y: 0); w.scaleBy(x: s, y: 1)
                w.shape("M2 34Q14 6 44 6Q46 26 28 44Q14 50 2 46Z", 0x3f6a2c); w.shape("M4 36Q16 12 40 10Q40 26 26 40Q14 46 4 44Z", 0x7fae3a); w.line("M20 14Q26 28 18 44", 0x2a3a1c, 3); w.line("M30 11Q34 22 28 38", 0x2a3a1c, 1.8)
                w.shape("M2 44Q22 42 34 50Q36 60 28 64L34 80Q28 80 24 68Q18 74 12 68Q4 60 2 44Z", 0x3f6a2c); w.shape("M6 47Q22 45 31 52Q32 60 22 64Q12 62 6 47Z", 0xffbf2e); w.line("M14 62Q22 66 29 60", 0x2a3a1c, 2); w.dot(27, 66, 1.8, 0xffd75a) }
            c.oval(48, 44, 3.4, 16, 0x2f4a20); c.dot(48, 27, 3.8, 0x2f4a20); c.line("M47 25Q42 14 38 12M49 25Q54 14 58 12", dark, 1.4)

        case .yunnanMonkey:
            c.line("M2 80Q48 72 94 80", 0x714425, 9); c.line("M2 78Q48 70 94 78", 0x9a6238, 5); c.line("M70 70Q92 74 86 92", 0x33343a, 6); solid("M24 78Q20 48 40 42H58Q78 48 74 78Z", 0x3b3d45, 0x24252b, dx: 5); c.shape("M36 78Q32 54 48 48Q64 54 62 78Z", white); c.line("M28 56Q20 68 34 74M70 56Q78 68 64 74", 0x3b3d45, 9); c.dot(35, 75, 4.4, 0x24252b); c.dot(63, 75, 4.4, 0x24252b)
            solid("M26 32Q26 8 48 4Q70 8 70 32Q70 48 48 50Q26 48 26 32Z", 0x3b3d45, 0x24252b, dx: 4); c.shape("M40 10Q46 -2 50 0Q48 4 56 10Z", 0x24252b); c.oval(48, 33, 17, 15, white)
            // A pale face and full pink lips.
            c.oval(48, 32, 12.6, 12.4, 0xf7d9d0); eye(42.6, 28, 2.2); eye(53.4, 28, 2.2); c.shape("M45.6 32L48 29.6L50.4 32L48 33.6Z", 0xd9a09a); c.oval(48, 38.6, 7, 4.2, 0xf0808c); c.line("M42.4 38.6Q48 40.6 53.6 38.6", 0xb94a5a, 1.2); for x in [18, 82] as [CGFloat] { ball(x, 70, 7, Self.pine, Self.pineShade) }
        default: break
        }
    }
}
