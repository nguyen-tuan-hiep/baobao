import SwiftUI

/// Explore's further old sites, landscapes and city landmarks: the tenth set.
extension ExploreArt {
    func drawMarvels(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        func wall(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) { solid("M\(x) \(y)H\(x + w)V\(y + h)H\(x)Z", lit, shade, dx: min(5, w * 0.2), dy: 0) }
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32 = 0x5b6872, _ shade: UInt32 = 0x3f4a54) { solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade) }
        func ground(_ lit: UInt32 = 0x9ccb5d, _ shade: UInt32 = 0x78a843) { c.oval(48, 85, 45, 5, shade); c.oval(48, 83.4, 45, 5, lit) }
        func pond(_ y: CGFloat) { solid("M1 \(y)Q48 \(y - 8) 95 \(y)V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3) }
        func tree(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { c.line("M\(x) \(y)V\(y - r * 1.8)", Self.bark, 2.6); ball(x, y - r * 2.1, r, Self.leaf, Self.leafShade) }
        let white: UInt32 = 0xfafbfb, whiteShade: UInt32 = 0xd3dade, dark: UInt32 = 0x3f2c22, sand: UInt32 = 0xe6c284, sandShade: UInt32 = 0xbf9553, water: UInt32 = 0x4fb4dc, waterShade: UInt32 = 0x2f8dba, glass: UInt32 = 0xa9d8ee, glassShade: UInt32 = 0x6faccb, foam: UInt32 = 0xd2f1fb

        switch self {
        case .liangzhu:
            // A jade cong, square outside and round within, with its masks at the corners.
            c.oval(48, 85, 38, 5, 0x9f8048); solid("M16 26L48 34L80 26V74L48 86L16 74Z", 0xdcd9b4, 0xaaa878, dx: 0, dy: 0); c.shape("M48 34L80 26V74L48 86Z", 0xbcb98c); c.shape("M16 26L48 16L80 26L48 36Z", 0xeeecd2); c.oval(48, 21, 18, 7, 0xdcd9b4); c.oval(48, 19, 18, 7, 0xf6f4e0); c.oval(48, 19, 11, 4, 0x77754c)
            c.line("M16 41L48 50L80 41M16 57L48 67L80 57", 0x8f8c5e, 2.6)
            for y in [0, 16, 32] as [CGFloat] { c.dot(38, 39.5 + y, 2.6, 0x8f8c5e); c.dot(58, 39.5 + y, 2.6, 0x7d7a50); c.dot(38, 39.5 + y, 1.1, 0xf6f4e0); c.dot(58, 39.5 + y, 1.1, 0xf6f4e0); c.line("M44 \(45.5 + y)L52 \(45.5 + y)", 0x7d7a50, 2) }

        case .easternQing:
            solid("M0 60Q22 30 48 38Q74 26 96 58V80H0Z", 0x8fb566, 0x6a8f46, dx: 0, dy: 3); ground(); c.shape("M38 88L44 64H52L60 88Z", 0xe4dcc4)
            solid("M20 66Q22 40 48 38Q74 40 76 66Z", 0xa9b87a, 0x7f8f55, dx: 5); wall(16, 58, 64, 20, 0xb9aa94, 0x8d7f69); c.shape("M42 78V68Q42 62 48 62Q54 62 54 68V78Z", dark); wall(34, 42, 28, 16, Self.red, Self.redShade); c.box(43, 48, 10, 10, 4, dark); eaves(48, 44, 22, 8, Self.gold, Self.goldShade); wall(40, 31, 16, 5, Self.red, Self.redShade); eaves(48, 33, 15, 9, Self.gold, Self.goldShade)
            for x in [10, 86] as [CGFloat] { c.box(x - 2, 58, 4, 26, 1, white); c.box(x - 6, 62, 12, 3, 1, whiteShade); c.dot(x, 56, 3, whiteShade) }

        case .bingling:
            solid("M4 80V30L14 14L28 22L40 6L58 12L70 4L92 24V80Z", 0xd49a6a, 0xa86d48, dx: 6, dy: 0); c.line("M8 34L24 30M66 16L88 26M72 48L90 44M8 56L20 52", 0xa86d48, 1.8)
            c.shape("M26 80V38Q28 20 46 20Q64 20 66 38V80Z", 0x8a5230)
            // The great seated Maitreya.
            solid("M30 80Q30 54 38 48H54Q62 54 62 80Z", 0xe8c79c, 0xba9264, dx: 4); solid("M36 38Q36 26 46 26Q56 26 56 38Q56 48 46 48Q36 48 36 38Z", 0xe8c79c, 0xba9264, dx: 3); ball(46, 25, 5, 0xba9264, 0x966e44); c.line("M41 38H44M48 38H51M44 43Q46 44.6 48 43", dark, 1.3); c.line("M38 56Q46 64 54 56M36 64Q46 72 57 64", 0xba9264, 1.6)
            for (x, y) in [(14, 44), (14, 64), (76, 36), (84, 56), (74, 62)] as [(CGFloat, CGFloat)] { c.box(x - 3, y - 5, 7, 10, 3, 0x6a3a1e) }; solid("M1 80Q48 74 95 80V86Q48 92 1 86Z", 0xd3a65c, 0xa97f3c, dx: 0, dy: 2)

        case .gaochang:
            ground(sand, sandShade); c.dot(82, 16, 7, 0xffc94a); solid("M2 82V54L10 48L18 54L30 50V82Z", 0xd9a55e, 0xa97837, dx: 4, dy: 0); solid("M66 82V58L76 50L84 56L94 52V82Z", 0xd9a55e, 0xa97837, dx: 4, dy: 0)
            solid("M26 82V40L34 34V24L42 18L56 20L62 28V38L70 44V82Z", 0xe6b873, 0xb58546, dx: 8, dy: 0); for (x, y) in [(38, 34), (52, 34), (34, 54), (48, 54), (60, 56)] as [(CGFloat, CGFloat)] { c.box(x - 3, y - 4, 6, 9, 3, 0x7a5022) }; c.box(41, 66, 14, 16, 6, 0x7a5022); c.line("M28 46H66M27 63H68M6 64H26M70 66H90", 0xb58546, 1.4)

        case .kaiyuan:
            ground(); wall(30, 58, 36, 22, Self.red, Self.redShade); c.box(43, 64, 10, 16, 1, dark); for x in [34, 39, 56, 61] as [CGFloat] { c.box(x - 1, 60, 2.4, 20, 0, 0xf4dca8) }; eaves(48, 60, 27, 12, 0xd9683f, 0xa9462a)
            // The twin stone pagodas.
            for x in [15, 81] as [CGFloat] { for i in 0..<5 { let w = 20 - CGFloat(i) * 2, y = 70 - CGFloat(i) * 11; wall(x - w / 2, y, w, 12, 0xcfc8b8, 0x9f9786); c.box(x - 1.8, y + 4, 3.6, 7, 1.6, dark); solid("M\(x - w * 0.5) \(y - 2)H\(x + w * 0.5)L\(x + w * 0.5 + 3) \(y + 2)H\(x - w * 0.5 - 3)Z", 0x8d8574, 0x6d6656, dx: 2) }; c.line("M\(x) 24V12", 0x6d6656, 2.4); c.dot(x, 13, 2, Self.gold) }

        case .guangji:
            pond(66); for (x, w) in [(2, 16), (78, 16)] as [(CGFloat, CGFloat)] { solid("M\(x) 58H\(x + w)L\(x + w - 2) 80H\(x + 2)Z", 0xc9c3b2, 0x989180, dx: 4, dy: 0) }; c.box(0, 54, 22, 5, 1, 0xdedacb); c.box(74, 54, 22, 5, 1, 0xdedacb)
            for x in [10, 86] as [CGFloat] { for k in [-6, 6] as [CGFloat] { c.box(x + k - 1, 38, 2.2, 16, 0, Self.red) }; eaves(x, 40, 11.5, 8); c.box(x - 5, 26, 10, 7, 0, Self.red); eaves(x, 28, 9, 9) }
            // The boats that make its middle.
            c.box(18, 62, 60, 4, 1, 0xb98052); for x in [26, 38, 50, 62] as [CGFloat] { solid("M\(x - 2) 65H\(x + 10)Q\(x + 9) 75 \(x + 4) 75Q\(x - 1) 75 \(x - 2) 65Z", 0x9a6238, 0x6d4020, dx: 2) }; c.line("M20 62V54H76V62M34 54V62M48 54V62M62 54V62", 0x6d4020, 1.4); c.line("M20 82H36M54 84H72", foam, 1.6)

        case .nineDragon:
            ground(); c.box(2, 74, 92, 8, 1, 0xb9b1a0); wall(5, 34, 86, 40, 0x3f9ab8, 0x2a7690); c.line("M6 70Q16 62 24 70Q32 62 40 70Q48 62 56 70Q64 62 72 70Q80 62 90 70", 0x5fc0a0, 3.4); eaves(48, 34, 47, 13, Self.gold, Self.goldShade)
            for (x, k) in [(17, 0xf2b632), (38, 0x7a4fa8), (59, 0xf2b632), (80, 0xe8e4d4)] as [(CGFloat, UInt32)] { c.line("M\(x - 8) 62Q\(x - 10) 52 \(x) 54Q\(x + 9) 55 \(x + 6) 47Q\(x + 3) 42 \(x - 2) 45", k, 4.2); c.dot(x - 4, 45.5, 3.6, k); c.dot(x - 5, 44.6, 0.9, dark); c.line("M\(x - 3) 42L\(x + 1) 39M\(x + 1) 54L\(x) 59M\(x - 6) 57L\(x - 3) 60", k, 1.6) }; c.dot(27.5, 47, 2.4, 0xf0592e); c.dot(69.5, 47, 2.4, 0xf0592e)

        case .jinci:
            ground(); wall(16, 42, 64, 26, Self.red, Self.redShade); for x in [20, 32, 44, 56, 68, 76] as [CGFloat] { c.box(x - 1.4, 40, 3, 28, 0, 0x6b4a34); c.line("M\(x + 1.6) 44Q\(x - 2.4) 48 \(x + 1.4) 52Q\(x - 2.4) 56 \(x + 1.4) 60", Self.gold, 1.3) }; c.box(42, 50, 12, 18, 1, dark); eaves(48, 42, 43, 10, 0x4f8f7a, 0x33685a); c.box(26, 25, 44, 8, 0, Self.red); eaves(48, 27, 34, 14, 0x4f8f7a, 0x33685a)
            // The bridge that crosses the pool four ways.
            solid("M10 72Q48 66 86 72V84Q48 90 10 84Z", water, waterShade, dx: 0, dy: 2); solid("M4 74Q48 60 92 74V79Q48 66 4 79Z", 0xdedacb, 0xaca694, dx: 0, dy: 2); c.line("M36 88L42 68M60 88L54 68", 0xdedacb, 3); c.line("M20 73V82M34 70V84M62 70V84M76 73V82", 0xaca694, 2.6)

        case .tashilhunpo:
            solid("M0 70L16 34L30 46L50 14L70 40L82 28L96 62V84H0Z", 0xb39a7c, 0x8a7255, dx: 6, dy: 2); wall(4, 58, 26, 26, white, whiteShade); wall(68, 56, 26, 28, white, whiteShade); wall(26, 40, 44, 44, 0xa33a2c, 0x7a271c); c.box(26, 40, 44, 6, 0, 0x5a2018); c.box(4, 58, 26, 4, 0, 0x7a271c); c.box(68, 56, 26, 4, 0, 0x7a271c)
            for (x, y) in [(9, 66), (19, 66), (9, 75), (19, 75), (73, 65), (83, 65), (73, 75), (83, 75), (31, 52), (42, 52), (53, 52), (31, 64), (53, 64)] as [(CGFloat, CGFloat)] { c.box(x, y, 6, 6, 0, dark); c.box(x - 1, y - 1.6, 8, 2, 0, 0xf4dca8) }; c.box(41, 66, 13, 18, 1, dark); c.line("M41 66H54", Self.gold, 2.4); eaves(48, 38, 20, 11, Self.gold, Self.goldShade); c.line("M48 27V19", Self.goldShade, 2.2); c.dot(48, 19, 2.4, Self.gold)
            c.line("M4 50Q16 56 28 40M94 48Q82 54 70 40", 0x8a7255, 1); for (x, y, k) in [(9, 52, Self.tile), (15, 52, 0xffffff), (21, 48, Self.red), (89, 50, Self.leaf), (82, 50, Self.gold), (76, 46, Self.tile)] as [(CGFloat, CGFloat, UInt32)] { c.box(x - 2, y, 4, 5, 0, k) }

        case .loulan:
            ground(sand, sandShade); c.dot(16, 18, 7, 0xffc94a); solid("M52 82L56 46L62 40L60 28L68 22L78 26V38L84 44L90 82Z", 0xd3a463, 0xa1753a, dx: 7, dy: 0); c.line("M58 52H82M56 64H86", 0xa1753a, 1.5)
            // Poplar beams still standing after two thousand years.
            c.line("M12 82V46M26 82V40M40 82V48", 0x7d6248, 4.4); c.line("M8 50L30 43M22 45L45 53M12 64H26", 0x8f7456, 3.2); c.line("M12 46L9 41M26 40L29 34", 0x7d6248, 2.4); solid("M0 80Q14 72 30 79Q48 86 62 78Q80 74 96 80V86Q48 92 0 86Z", 0xf0d29a, 0xcaa261, dx: 0, dy: 2)

        case .yuanyang:
            solid("M0 40Q20 14 44 26Q66 6 96 32V84Q48 92 0 84Z", 0x6fae52, 0x4d8a3a, dx: 0, dy: 3); let shades: [UInt32] = [0xf7d9a8, 0xbfe3ee, 0xf2b9a0, 0x9fd6ea, 0xf7e2b8, 0xa8d8e8]
            for i in 0..<6 { let y = 38 + CGFloat(i) * 8.4, w = 20 + CGFloat(i) * 5; c.oval(46 + CGFloat(i % 2) * 8, y + 1.6, w, 5.6, 0x3f6f30); c.oval(46 + CGFloat(i % 2) * 8, y, w, 5.2, shades[i]) }; c.line("M26 46Q44 50 70 46M20 62Q46 68 78 62M22 79Q46 84 78 78", 0x4d8a3a, 1.8)
            for (x, y) in [(12, 34), (22, 30), (80, 34)] as [(CGFloat, CGFloat)] { c.box(x - 4, y, 8, 7, 0, 0xd9a55e); solid("M\(x - 7) \(y + 1)Q\(x) \(y - 11) \(x + 7) \(y + 1)Z", 0xb98a4a, 0x8f6630, dx: 2) }

        case .badain:
            c.dot(78, 14, 7, 0xffc94a); solid("M0 78L34 20Q38 14 42 20L78 78Z", 0xefc078, 0xc48d45, dx: 0, dy: 0); c.shape("M38 16Q46 36 40 50Q36 64 48 78H78L42 20Q40 16 38 16Z", 0xc98f48); solid("M42 80L68 42Q71 38 74 42L96 74V82Z", 0xf4cd8c, 0xd09c54, dx: 0, dy: 0); c.shape("M71 40Q78 56 70 66Q68 74 76 82H96V74L74 42Z", 0xd09c54)
            solid("M0 74Q40 66 96 76V84Q48 92 0 84Z", 0xf6d79c, 0xd3a862, dx: 0, dy: 3); c.oval(38, 80, 24, 5.4, waterShade); c.oval(38, 79.2, 23, 4.6, water); c.line("M26 79H38M42 81H52", foam, 1.3); c.line("M12 78V70M16 79V72M63 79V71M67 80V73", 0x6f9a3f, 1.8)

        case .jingpo:
            solid("M0 40Q16 22 34 32Q50 18 66 30Q84 20 96 38V60H0Z", 0x5fa04f, 0x417a38, dx: 0, dy: 3); c.box(0, 44, 96, 7, 1, water); solid("M0 50H96V76H0Z", 0x5b5a5e, 0x3f3e43, dx: 0, dy: 0); c.line("M6 56L10 72M90 56L86 72M30 54L28 70M66 54L70 70", 0x3f3e43, 2)
            // The Diaoshuilou falls, over black lava.
            for (x, w) in [(12, 14), (34, 26), (68, 16)] as [(CGFloat, CGFloat)] { solid("M\(x) 47H\(x + w)V77H\(x)Z", 0xf4fbfe, 0xbfe3f1, dx: 3, dy: 0); for j in 1..<Int(w / 5) { c.line("M\(x + CGFloat(j) * 5) 50V74", 0xbfe3f1, 1.4) } }; pond(77); for (x, r) in [(16, 5), (26, 4), (40, 6), (52, 6), (62, 4), (76, 6), (84, 4)] as [(CGFloat, CGFloat)] { c.dot(x, 77, r, 0xffffff) }; for x in [8, 26, 60, 86] as [CGFloat] { ball(x, 40, 6, Self.pine, Self.pineShade) }

        case .songshan:
            solid("M0 84L10 40L20 30L30 38L40 12L54 6L66 20L74 34L84 28L96 54V84Z", 0xb7a894, 0x8a7b68, dx: 7, dy: 0); c.line("M16 40L22 74M26 44L32 78M44 18L42 56M52 14L54 60M62 26L66 66M82 38L84 72", 0x8a7b68, 2.2); for (x, y, r) in [(12, 60, 7), (30, 40, 5), (72, 36, 5), (88, 60, 7), (46, 66, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            ground(); for (x, h) in [(24, 22), (36, 28), (50, 32), (64, 24), (75, 20)] as [(CGFloat, CGFloat)] { let w = h * 0.36; wall(x - w / 2, 84 - h, w, h, 0xd9b98a, 0xae8b58); for j in 1..<4 { c.box(x - w / 2 - 1.4, 84 - h + CGFloat(j) * h * 0.2, w + 2.8, 1.8, 0, 0x8a6a44) }; c.shape("M\(x - w * 0.6) \(84 - h)Q\(x) \(76 - h) \(x + w * 0.6) \(84 - h)Z", 0x8a6a44); c.dot(x, 79 - h, 1.6, 0x8a6a44) }

        case .kongtong:
            solid("M0 84V56L14 40L26 48L36 22L46 14L60 18L66 36L80 46L96 62V84Z", 0x6fa072, 0x4b7a52, dx: 7, dy: 0); c.shape("M36 24L46 14L60 18L64 32L58 54L48 44L42 58Z", 0xb5694a); c.line("M44 24L46 40M54 24L55 42", 0x8f4c32, 2); c.line("M20 84Q30 72 40 74Q52 70 46 58Q42 48 50 42", 0xe9e2cc, 3.4)
            wall(38, 8, 20, 9, Self.red, Self.redShade); c.box(45, 10, 6, 7, 2, dark); eaves(48, 10, 15, 8); wall(68, 38, 16, 9, Self.red, Self.redShade); eaves(76, 40, 12, 8); for (x, y, r) in [(10, 60, 7), (24, 58, 8), (66, 60, 8), (84, 66, 9), (34, 66, 6), (56, 72, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }; for (x, y, w) in [(14, 78, 18), (52, 84, 26), (84, 80, 16)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, 5, 0xeff5f7) }

        case .yarlung:
            c.shape("M20 40H76L68 84H28Z", 0x2f5c2a)
            solid("M34 40L52 6Q55 2 58 6L78 40Z", 0x8fa3b3, 0x6b7f90, dx: 9, dy: 0); c.shape("M42 26L52 6Q55 2 58 6L70 26L63 22L57 29L51 22Z", white); solid("M0 84V26L12 22L26 40L38 50L44 62L30 84Z", 0x5fa04f, 0x417a38, dx: 6, dy: 0); solid("M96 84V22L82 26L72 40L58 50L52 60L66 84Z", 0x4f8f46, 0x35692f, dx: 0, dy: 0)
            // The river turns right round the foot of the mountain.
            c.line("M50 48Q34 56 46 62Q66 68 56 74Q38 78 42 88", waterShade, 11); c.line("M50 47Q34 55 46 61Q66 67 56 73Q38 77 42 87", 0x59c3b4, 8); c.line("M46 60Q60 65 57 70M44 80Q42 84 43 86", foam, 1.6); for (x, y, r) in [(10, 40, 6), (20, 56, 7), (12, 72, 8), (86, 42, 6), (78, 58, 7), (86, 74, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .manasarovar:
            solid("M4 56L30 40L44 46L62 18Q66 14 70 19L92 56Z", 0xa08a78, 0x786454, dx: 8, dy: 0); c.shape("M54 31L62 18Q66 14 70 19L78 33L70 30L66 36L61 30Z", white); solid("M0 54H96V80Q48 92 0 80Z", 0x3f8fd0, 0x2a6ea8, dx: 0, dy: 3); c.line("M10 62H34M50 60H82M24 70H52M62 72H84", 0x9fd0f0, 1.8); solid("M0 78Q30 72 60 80Q80 84 96 78V85Q48 92 0 85Z", 0xcdb98a, 0x9f8c60, dx: 0, dy: 2)
            for (x, y, w) in [(20, 80, 12), (20, 75, 8), (20, 71, 5)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, 3.4, 0x9aa1a4) }; c.line("M20 70V44", 0x7d6248, 2.4); c.line("M20 46Q50 62 90 50", 0x7d6248, 1); for (x, y, k) in [(30, 50, Self.tile), (40, 53.6, 0xffffff), (50, 55.4, Self.red), (60, 55.6, Self.leaf), (70, 54.6, Self.gold), (80, 52.6, Self.tile)] as [(CGFloat, CGFloat, UInt32)] { c.box(x - 3, y, 6, 7, 0, k) }

        case .hohxil:
            solid("M0 60L20 30L34 44L54 18L72 40L82 32L96 54V70H0Z", 0x9db0bf, 0x73879a, dx: 7, dy: 0); for d in ["M12 42L20 30L28 38L22 42L18 38Z", "M44 31L54 18L64 30L58 34L53 28L49 34Z", "M77 36L82 32L89 43L84 42Z"] { c.shape(d, white) }; solid("M0 62Q48 54 96 62V84Q48 92 0 84Z", 0xd3c27a, 0xa99a50, dx: 0, dy: 3); c.oval(64, 68, 26, 4.6, waterShade); c.oval(64, 67.2, 25, 4, water)
            // A line of antelopes on the move.
            for (x, y, k) in [(16, 74, 1), (44, 78, 1.15), (74, 78, 1)] as [(CGFloat, CGFloat, CGFloat)] { var a = c; a.translateBy(x: x, y: y); a.scaleBy(x: k, y: k); a.line("M-6 0V8M-3 0V8M5 0V8M8 0V8", 0x8a6238, 1.7); a.oval(1, -2, 9, 4.4, 0xc99a62); a.oval(1, 0.6, 7, 2, 0xf3e6cf); a.line("M-7 -4L-11 -10", 0xc99a62, 3.6); a.oval(-12.6, -11, 3.4, 2.2, 0xc99a62); a.line("M-11 -12L-10 -21M-12.6 -12L-13 -21", dark, 1.1) }

        case .zhijin:
            solid("M2 88V30Q8 4 48 4Q88 4 94 30V88Z", 0x5a4a6a, 0x3f324d, dx: 5, dy: 3); c.shape("M10 86V34Q16 12 48 12Q80 12 86 34V86Z", 0x2e2440)
            for (x, h, k) in [(18, 20, 0xe8a05a), (30, 28, 0xd9729a), (42, 14, 0xe8c25a), (58, 24, 0x6fc0d8), (70, 16, 0xe8a05a), (79, 24, 0xd9729a)] as [(CGFloat, CGFloat, UInt32)] { c.shape("M\(x - 5) 15Q\(x - 1) \(15 + h * 0.5) \(x) \(15 + h)Q\(x + 1) \(15 + h * 0.5) \(x + 5) 15Z", k) }
            // The Silver Rain Tree, a stalagmite like piled petals.
            for i in 0..<7 { let w = 13 - CGFloat(i) * 1.5, y = 82 - CGFloat(i) * 6.4; c.oval(46, y, w, 4.2, 0xc9a86a); c.oval(45, y - 1.6, w * 0.86, 3, 0xfbe9bd) }; for (x, h, k) in [(20, 22, 0x6fc0d8), (30, 14, 0x9a7fd0), (68, 26, 0xe88a6a), (78, 16, 0x6fc09a)] as [(CGFloat, CGFloat, UInt32)] { solid("M\(x - 6) 86Q\(x - 2) \(86 - h * 0.6) \(x) \(86 - h)Q\(x + 2) \(86 - h * 0.6) \(x + 6) 86Z", k, 0x4d4066, dx: 2, dy: 0) }; c.oval(48, 86, 38, 2.6, 0x6fc0d8)

        case .wugong:
            solid("M0 60L24 26Q27 22 31 26L60 64Z", 0xa9c46a, 0x7f9c46, dx: 9, dy: 0); solid("M20 86L58 20Q62 14 66 20L96 62V86Z", 0xc5d277, 0x96a84c, dx: 12, dy: 0); solid("M0 86V64Q18 50 40 66Q58 78 80 74L96 80V86Q48 92 0 86Z", 0x9fbe58, 0x7a9a3c, dx: 0, dy: 3); c.line("M34 76Q46 66 48 54Q56 44 58 34Q62 26 62 19", 0xf0e6cc, 2.6)
            c.box(56, 12, 12, 7, 1, 0xa7a290); c.box(59, 6, 6, 6, 1, 0xa7a290); for (x, y, k) in [(22, 76, 0xf0592e), (34, 82, 0x3f8fd0), (50, 80, 0xffc23d), (72, 66, 0xf0592e), (82, 72, 0x3f8fd0)] as [(CGFloat, CGFloat, UInt32)] { c.shape("M\(x - 7) \(y + 4)L\(x) \(y - 6)L\(x + 7) \(y + 4)Z", k); c.shape("M\(x - 2) \(y + 4)L\(x) \(y - 2)L\(x + 2) \(y + 4)Z", dark) }; c.oval(12, 48, 14, 4, 0xf4f8fa); c.oval(86, 44, 12, 3.6, 0xf4f8fa)

        case .chinaZun:
            c.oval(48, 86, 36, 4, 0x979fa6); for (x, h, w) in [(12, 34, 12), (24, 46, 11), (72, 42, 11), (84, 30, 12)] as [(CGFloat, CGFloat, CGFloat)] { wall(x - w / 2, 85 - h, w, h, 0xb7ccd8, 0x8aa6b6) }
            // Waisted, like the bronze cup it is named after.
            solid("M32 85Q42 50 34 4Q48 0 62 4Q54 50 64 85Z", 0x86c1dd, 0x4c8fb2, dx: 7, dy: 0); c.line("M40 5Q46 50 40 84M48 3V84M56 5Q50 50 56 84", foam, 1.1); for y in stride(from: 14, through: 78, by: 8) { c.line("M38 \(y)H58", 0x4c8fb2, 0.8) }; c.shape("M34 4Q48 0 62 4L61.4 9Q48 5 34.6 9Z", 0xf2f9fc)

        case .wangfujing:
            c.shape("M26 88L40 58H56L70 88Z", 0xd6cbb8); wall(0, 26, 34, 58, 0xe5b98c, 0xb98a5c); wall(62, 22, 34, 62, 0xcfd8dc, 0x9fabb1); c.box(3, 38, 26, 14, 1, glass); c.box(66, 34, 26, 16, 1, glass); c.box(3, 56, 26, 12, 1, glass); c.box(66, 54, 26, 12, 1, glass); c.box(1, 70, 30, 5, 1, Self.red); c.box(64, 68, 30, 5, 1, 0x3f8fd0); eaves(17, 28, 19, 9, 0x4f8f7a, 0x33685a)
            // The gate over the street, with the well that named it.
            c.line("M34 84V38M62 84V38", Self.red, 4); c.box(30, 40, 36, 9, 1, Self.tile); c.line("M36 44.6H60", Self.gold, 2.4); eaves(48, 40, 23, 9, Self.gold, Self.goldShade); c.oval(48, 82, 11, 4.4, 0x8d8574); c.oval(48, 79, 11, 4.4, 0xd6ccb4); c.oval(48, 79, 6.6, 2.4, dark); for x in [37.5, 58.5] as [CGFloat] { ball(x, 55, 3.6, 0xf0592e, 0xc23a18) }

        case .swfc:
            c.oval(48, 86, 38, 4, 0x979fa6); for (x, h, w) in [(12, 38, 13), (26, 26, 12), (74, 32, 13), (86, 44, 12)] as [(CGFloat, CGFloat, CGFloat)] { wall(x - w / 2, 85 - h, w, h, 0xb7ccd8, 0x8aa6b6) }
            // The one with a hole in the top.
            solid("M30 85L38 2H58L66 85Z", 0x8fb9d6, 0x5a88a8, dx: 8, dy: 0); c.shape("M42 7H54.4L52.8 18H43.6Z", 0xe9f5fb); c.shape("M42 7H54.4L53.8 11H42.6Z", 0xcfe6f2); c.line("M48 20L38 84M48 20L58 84", 0xd2f1fb, 1.2); for y in stride(from: CGFloat(26), through: 80, by: 6) { c.line("M\(38 - (y - 26) * 0.09) \(y)H\(58 + (y - 26) * 0.09)", 0x5a88a8, 0.8) }

        case .jiefangbei:
            c.oval(48, 86, 38, 4, 0x979fa6); for (x, h, w) in [(10, 52, 14), (24, 38, 11), (74, 44, 12), (87, 58, 14)] as [(CGFloat, CGFloat, CGFloat)] { wall(x - w / 2, 85 - h, w, h, 0x9cb6cc, 0x7391ab); for j in 0..<4 { c.line("M\(x - w * 0.28) \(92 - h + CGFloat(j) * 8)H\(x + w * 0.2)", 0xffe9a8, 1.8) } }
            solid("M38 82V24L40 20H56L58 24V82Z", 0xf0e2c4, 0xc6b48e, dx: 6, dy: 0); c.line("M43 30V80M53 30V80", 0xc6b48e, 1.2); c.box(35, 20, 26, 4, 1, 0xc6b48e); c.box(40, 9, 16, 11, 1, 0xf0e2c4); c.dot(48, 14.6, 4.6, dark); c.dot(48, 14.6, 3.7, white); c.line("M48 12V14.8H50.4", dark, 1); c.shape("M39 9H57L52 4H44Z", 0xc6b48e); c.line("M48 5V0", dark, 1.6); c.line("M48 34V66", 0xb98317, 4); c.box(30, 78, 36, 5, 1, 0xd9c8a0); c.box(26, 82, 44, 4, 1, 0xb9a87c)

        case .globalCenter:
            c.oval(48, 86, 46, 4, 0x979fa6); solid("M2 84V54Q2 48 8 47L24 38Q48 24 72 38L88 47Q94 48 94 54V84Z", glass, glassShade, dx: 7, dy: 0); c.line("M8 47Q48 10 88 47", white, 5); c.line("M8 50Q48 14 88 50", glassShade, 1.4); for x in stride(from: 10, through: 86, by: 7.6) { c.line("M\(x) 52V84", white, 1.2) }; c.line("M4 60H92M4 70H92", white, 1.2)
            // The sea and its beach are indoors.
            c.shape("M26 84V62Q48 50 70 62V84Z", 0xffe7a8); c.shape("M26 74Q34 70 40 74Q48 78 56 74Q64 70 70 74V84H26Z", water); c.dot(60, 64, 3.6, 0xffa94a); c.line("M35 74V63", Self.bark, 1.8); c.line("M35 63Q30 60 28 64M35 63Q40 59 42 64M35 63Q35 58 38 58", Self.leaf, 2.4); c.line("M44 80Q50 77 56 80", foam, 1.6)

        case .shamian:
            pond(78); c.box(4, 76, 88, 5, 1, 0xc9c3b2); wall(18, 38, 60, 38, 0xf3dba4, 0xc9a963); c.box(15, 34, 66, 5, 1, white); solid("M30 34L48 22L66 34Z", white, whiteShade, dx: 5); c.dot(48, 30, 2.6, 0xc9a963); for y in [43, 60] as [CGFloat] { for i in 0..<5 { let x = 23 + CGFloat(i) * 11; c.box(x - 1, y - 1, 8, 13, 4, white); c.box(x, y, 6, 12, 3, 0x5f8f7a) } }; c.box(18, 56, 60, 2.6, 0, white)
            // Banyans along the canal.
            for x in [9, 87] as [CGFloat] { c.line("M\(x) 78V50M\(x - 3) 78L\(x) 60M\(x + 3) 78L\(x) 60", Self.bark, 2.6); ball(x, 42, 12, Self.leaf, Self.leafShade); c.line("M\(x - 7) 52V60M\(x + 6) 52V62", 0x8a6a44, 1) }; c.line("M66 76V60", 0x33302f, 2); c.dot(66, 58, 3, 0xfff0a8)

        case .venetian:
            pond(72); wall(24, 46, 70, 28, 0xf6dcb4, 0xcda670); for i in 0..<6 { let x = 28 + CGFloat(i) * 11; c.box(x, 58, 7, 15, 3.5, 0x8a5a4a); c.box(x + 1, 49, 5, 6, 2.5, white) }; c.line("M24 46H94", white, 3); for i in 0..<10 { c.shape("M\(25 + CGFloat(i) * 7) 45L\(28 + CGFloat(i) * 7) 40L\(31 + CGFloat(i) * 7) 45Z", white) }
            wall(7, 26, 15, 50, 0xc8623f, 0x97432a); c.line("M11 28V74M15 28V74", 0x97432a, 1); c.box(5, 22, 19, 4, 1, white); c.box(8, 14, 13, 8, 0, white); for x in [10, 14, 18] as [CGFloat] { c.box(x - 1, 15.4, 2, 6.6, 1, dark) }; solid("M6 14L14.5 0L23 14Z", 0x4f9a86, 0x2f7362, dx: 3)
            solid("M34 78Q56 88 80 76L86 68Q84 84 66 86H50Q38 86 30 74Z", 0x33302f, 0x1d1b1b, dx: 0, dy: 2); c.line("M70 80V60M70 62L82 84", dark, 1.6); c.dot(70, 57, 2.8, 0xf4d3a4); c.line("M66.6 55H73.6", 0xe6c284, 1.8); c.line("M70 60V70", Self.red, 4); c.box(44, 74, 14, 6, 2, Self.red)

        case .xinghai:
            pond(60); c.line("M0 48Q48 62 96 48M0 58H96", 0x8d989f, 1.8); for x in [22, 74] as [CGFloat] { c.box(x - 2, 34, 4, 28, 0, 0x8d989f); c.line("M\(x) 36L\(x - 20) 58M\(x) 36L\(x + 20) 58M\(x) 36L\(x - 10) 58M\(x) 36L\(x + 10) 58", 0xb7c2c8, 0.9) }
            c.oval(48, 80, 44, 8, 0x78a843); c.oval(48, 78, 44, 8, 0x9ccb5d); c.oval(48, 78, 26, 5, 0xd9cfb8); c.shape("M48 74.6L50 77.4H56L51.4 79L53 82L48 80.4L43 82L44.6 79L40 77.4H46Z", Self.gold); c.line("M48 76V24", white, 4.4); c.line("M49.4 76V24", whiteShade, 1.6); c.dot(48, 22, 4, Self.gold); for (y, s) in [(34, 1), (48, -1), (60, 1)] as [(CGFloat, CGFloat)] { c.line("M48 \(y + 5)Q\(48 + 8 * s) \(y) \(48) \(y - 4)", Self.gold, 2.4) }
            for (x, y) in [(20, 24), (30, 16), (70, 20)] as [(CGFloat, CGFloat)] { c.line("M\(x - 5) \(y)Q\(x - 2) \(y - 4) \(x) \(y)Q\(x + 2) \(y - 4) \(x + 5) \(y)", 0x6d7a82, 1.5) }; for x in [12, 84] as [CGFloat] { ball(x, 74, 5, Self.leaf, Self.leafShade) }

        case .grandBazaar:
            ground(0xe4d3b0, 0xb9a67c); wall(26, 48, 66, 36, 0xd9a262, 0xa97437); for i in 0..<4 { let x = 31 + CGFloat(i) * 15; c.shape("M\(x) 84V66Q\(x) 60 \(x + 5) 56Q\(x + 10) 60 \(x + 10) 66V84Z", 0x7a4a22); c.shape("M\(x + 1.6) 84V67Q\(x + 1.6) 62 \(x + 5) 59Q\(x + 8.4) 62 \(x + 8.4) 67V84Z", glass) }; c.line("M26 51H92", 0x3f9ab8, 3); solid("M42 48Q40 30 58 24Q76 30 74 48Z", 0x3fa5b8, 0x277a8c, dx: 6); c.line("M58 24V15", Self.goldShade, 2); c.dot(58, 15, 2.2, Self.gold); c.line("M50 30Q46 38 48 47M66 30Q70 38 68 47", 0x9fdce4, 1.4)
            // The Silk Road tower.
            solid("M8 84L10 22H20L22 84Z", 0xc98a4c, 0x97602c, dx: 4, dy: 0); for y in [32, 44, 56, 68] as [CGFloat] { c.line("M9 \(y)L15 \(y + 4)L21 \(y)M9 \(y + 4)L15 \(y)L21 \(y + 4)", 0xf4dca8, 1) }; c.box(6, 18, 18, 5, 1, 0xf4dca8); c.box(10, 10, 10, 8, 0, 0xc98a4c); solid("M9 10Q9 3 15 1Q21 3 21 10Z", 0x3fa5b8, 0x277a8c, dx: 2)

        case .templeStreet:
            c.shape("M22 88L38 56H58L74 88Z", 0x4b5364); for (x, k, s) in [(0, 0x5d6780, 0x454d63), (70, 0x6d7690, 0x4f5770)] as [(CGFloat, UInt32, UInt32)] { wall(x, 6, 26, 78, k, s); for (i, j) in [(0, 0), (1, 0), (0, 1), (1, 1), (0, 2), (1, 2), (0, 3), (1, 3)] as [(CGFloat, CGFloat)] { c.box(x + 4 + i * 10, 12 + j * 12, 6, 7, 0, (i + j).truncatingRemainder(dividingBy: 2) == 0 ? 0xffe08a : 0x8e98b4) } }
            for (x, y, w, h, k) in [(20, 14, 26, 9, 0xe8463a), (52, 24, 24, 9, 0x35c28a), (24, 30, 9, 22, 0xffb52e), (64, 38, 9, 18, 0xe85a9a)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] { c.box(x - 1.4, y - 1.4, w + 2.8, h + 2.8, 2, white); c.box(x, y, w, h, 1.4, k); w > h ? c.line("M\(x + 4) \(y + h / 2)H\(x + w - 4)", 0xfff6d8, 2.6) : c.line("M\(x + w / 2) \(y + 4)V\(y + h - 4)", 0xfff6d8, 2.6) }
            for (x, k) in [(4, 0xe8463a), (66, 0x3f8fd0)] as [(CGFloat, UInt32)] { c.box(x + 2, 72, 24, 13, 1, 0xb98052); c.line("M\(x + 3) 72V60M\(x + 25) 72V60", 0x33302f, 1.6); solid("M\(x) 62L\(x + 4) 54H\(x + 24)L\(x + 28) 62Z", k, white, dx: 0, dy: 0); for j in 0..<3 { c.shape("M\(x + 5 + CGFloat(j) * 8) 54H\(x + 9 + CGFloat(j) * 7.4)L\(x + 9 + CGFloat(j) * 8) 62H\(x + 5 + CGFloat(j) * 8)Z", white) }; for j in 0..<4 { c.dot(x + 6 + CGFloat(j) * 5.4, 70, 2.6, [0xffc23d, 0xf0592e, 0x6fb35a, 0xf28ab2][j]) }; c.dot(x + 14, 65, 1.8, 0xfff0a8) }
        default: break
        }
    }
}
