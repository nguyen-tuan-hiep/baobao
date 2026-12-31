import SwiftUI

/// Explore's ruins and digs, more landmarks of its cities, and more of its animals: the ninth set.
extension ExploreArt {
    func drawFinds(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        func wall(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) { solid("M\(x) \(y)H\(x + w)V\(y + h)H\(x)Z", lit, shade, dx: min(5, w * 0.2), dy: 0) }
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32 = 0x5b6872, _ shade: UInt32 = 0x3f4a54) { solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade) }
        func legs(_ xs: [CGFloat], _ y: CGFloat, _ h: CGFloat, _ w: CGFloat, _ color: UInt32) { for x in xs { c.line("M\(x) \(y)V\(y + h)", color, w) } }
        func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 1.7) { c.dot(x, y, r, 0x2a2320); c.dot(x - r * 0.3, y - r * 0.35, r * 0.35, 0xffffff) }
        func ground(_ lit: UInt32 = 0x9ccb5d, _ shade: UInt32 = 0x78a843) { c.oval(48, 85, 45, 5, shade); c.oval(48, 83.4, 45, 5, lit) }
        let white: UInt32 = 0xfafbfb, whiteShade: UInt32 = 0xd3dade, dark: UInt32 = 0x3f2c22, sand: UInt32 = 0xe6c284, sandShade: UInt32 = 0xbf9553, brick: UInt32 = 0x9aa1a4, brickShade: UInt32 = 0x70777b, thatch: UInt32 = 0xd9b25c, thatchShade: UInt32 = 0xae8836, water: UInt32 = 0x4fb4dc, waterShade: UInt32 = 0x2f8dba, glass: UInt32 = 0xa9d8ee, glassShade: UInt32 = 0x6faccb

        switch self {
        case .banpo:
            ground(0xd9b67c, 0xb08a4e); wall(12, 58, 30, 24, 0xc79a66, 0x9a7040); solid("M4 62L27 24L50 62Z", thatch, thatchShade, dx: 7, dy: 3); c.line("M27 28L17 58M27 28V59M27 28L37 58", thatchShade, 1.6); c.box(21, 64, 12, 18, 5, dark)
            // The red bowl with a fish-mouthed face.
            solid("M46 58H94Q92 82 78 87H62Q48 82 46 58Z", 0xd8693c, 0xa84720, dx: 6); c.oval(70, 58, 24, 7, 0xa84720); c.oval(70, 58, 21, 5, 0x7d3214); c.dot(70, 71, 7, dark); c.dot(70, 72, 5.4, 0xd8693c); c.line("M66 71H69M71 71H74", dark, 1.3); c.shape("M63 72L54 68V76ZM77 72L86 68V76Z", dark); c.shape("M70 63L67 66H73Z", dark)

        case .mawangdui:
            // The painted silk that lay over the coffin, in the shape of a T.
            c.box(4, 6, 88, 4, 2, 0x6b4a34); solid("M8 9H88V36H66V84H30V36H8Z", 0xa8442e, 0x7a2c1c, dx: 4); c.line("M12 13H84V32H62V80H34V32H12Z", 0xe0a84a, 1.6); c.dot(74, 21, 6, 0xf2c14a); c.shape("M71 23L74 17L77 23Z", dark); c.shape("M16 16Q28 16 26 28Q20 28 17 23Q22 23 22 19Q19 18 16 16Z", 0xf4ead0)
            c.line("M34 28Q42 14 48 24Q54 14 62 28", 0x5fae9a, 2.6); c.dot(48, 40, 3.6, 0xf6d3b3); c.shape("M42 54Q43 44 48 44Q53 44 54 54Z", 0xf4ead0); c.line("M37 44Q34 54 42 60Q52 66 44 76M59 44Q62 54 54 60Q44 66 52 76", 0x5fae9a, 2.8); c.line("M38 58H58", 0xe0a84a, 2.4); c.line("M34 84V91M42 84V91M54 84V91M62 84V91", 0xe0a84a, 2)

        case .jinsha:
            // The gold foil: a whirling sun with four birds around it.
            c.dot(49, 50, 43, 0xb98317); c.dot(48, 48, 43, 0xf2bd3a); c.dot(48, 48, 38, 0xb98317); c.dot(48, 48, 36.6, 0xf2bd3a); for k in 0..<12 { c.about(48, 48, turn: Double(k) * 30).shape("M48 38Q56 34 52 24Q49 29 44 38Z", 0x9a6a10) }; c.dot(48, 48, 10.6, 0xf2bd3a); c.dot(48, 48, 8, 0xffd868)
            for k in 0..<4 { let g = c.about(48, 48, turn: Double(k) * 90); g.shape("M30 19Q40 11 52 15L62 12L58 17L66 20L54 20Q44 24 34 20L28 23Z", 0x9a6a10); g.line("M46 20L44 24M50 20L49 24", 0x9a6a10, 1.4) }

        case .qianling:
            solid("M0 74Q22 22 48 18Q74 22 96 74Z", 0x8fb566, 0x6a8f46, dx: 6, dy: 3); solid("M0 74H96V84Q48 92 0 84Z", 0xb5cc7a, 0x8fa654, dx: 0, dy: 3); c.shape("M42 88L46 46H50L56 88Z", 0xe4dcc4)
            for (x, y, h) in [(33, 60, 14), (63, 60, 14), (22, 74, 20), (74, 74, 20)] as [(CGFloat, CGFloat, CGFloat)] { c.box(x - h * 0.3, y - 1, h * 0.6, 3, 1, brickShade); solid("M\(x - h * 0.22) \(y)V\(y - h * 0.7)H\(x + h * 0.22)V\(y)Z", 0xc9ced1, 0x979fa6, dx: 2, dy: 0); c.dot(x, y - h * 0.82, h * 0.2, 0xc9ced1) }
            // The stone that was left without a word.
            solid("M4 88V56Q4 48 12 48Q20 48 20 56V88Z", 0x7b858b, 0x5a6369, dx: 3); c.box(1, 84, 22, 5, 1, 0x5a6369); solid("M76 88V56Q76 48 84 48Q92 48 92 56V88Z", 0x7b858b, 0x5a6369, dx: 3); c.box(73, 84, 22, 5, 1, 0x5a6369)

        case .famen:
            c.oval(48, 86, 40, 4, 0x979fa6); for i in 0..<8 { let w = 40 - CGFloat(i) * 3.4, y = 76 - CGFloat(i) * 8; wall(48 - w / 2, y, w, 9, 0xc98a5c, 0x97603a); c.box(48 - w / 2 - 2.4, y - 1.4, w + 4.8, 2.6, 0.6, 0x7a4a2a); for k in [-0.28, 0, 0.28] as [CGFloat] { c.box(48 + w * k - 1.6, y + 2.6, 3.2, 5, 1.4, dark) } }
            solid("M37 19Q48 9 59 19Z", 0x7a4a2a, 0x5a341c, dx: 3); c.line("M48 13V3", Self.goldShade, 2.6); c.dot(48, 4, 2.4, Self.gold); c.box(41, 77, 14, 9, 1, Self.red); eaves(48, 78, 12, 6); for x in [12, 84] as [CGFloat] { c.line("M\(x) 86V74", Self.bark, 3); ball(x, 68, 9, Self.pine, Self.pineShade) }

        case .jiaohe:
            solid("M2 88L10 58H86L94 88Z", 0xcfa05f, 0xa0753a, dx: 5, dy: 0); c.line("M20 64L16 86M36 62L34 88M54 62V88M70 63L74 88", 0xa0753a, 2)
            for (x, y, w) in [(12, 38, 16), (30, 24, 20), (52, 34, 16), (70, 28, 15)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x) 60V\(y + 4)L\(x + w * 0.2) \(y)L\(x + w * 0.45) \(y + 6)L\(x + w * 0.7) \(y + 1)L\(x + w) \(y + 9)V60Z", sand, sandShade, dx: 4, dy: 0); c.box(x + w * 0.28, y + 14, w * 0.26, 8, 2, 0x8a6230) }; c.box(38, 48, 8, 12, 3, 0x8a6230); c.dot(84, 14, 6, 0xffc94a)

        case .kizil:
            solid("M0 86V34L14 22L34 28L52 12L72 24L96 18V86Z", 0xd98a5c, 0xaa5f36, dx: 5, dy: 3); c.line("M4 42L40 38L92 44M2 62L50 58L94 64", 0xaa5f36, 1.6); for (x, y) in [(14, 50), (32, 48), (50, 34), (66, 50), (82, 52), (24, 70), (62, 70), (78, 72)] as [(CGFloat, CGFloat)] { c.box(x - 5, y - 6, 10, 12, 4, 0x5a2c16) }
            c.line("M24 77H86M32 54V77M50 40V77M66 56V77M24 58H40M44 41H58", 0x8a5a34, 1.8); c.box(38, 58, 20, 28, 9, 0x5a2c16); c.dot(48, 72, 11, 0x3f8f9a); c.dot(48, 66, 4, 0xf4d3a4); solid("M39 84Q40 72 48 71Q56 72 57 84Z", 0xc8553a, 0x963820, dx: 2); c.oval(48, 87, 44, 3, 0x8ab05a)

        case .yumen:
            solid("M0 78Q30 66 60 76Q80 80 96 72V86Q48 94 0 86Z", sand, sandShade, dx: 0, dy: 3); solid("M16 80L22 30L30 26L42 30L56 25L68 30L76 28L82 80Z", 0xd9aa62, 0xa97b38, dx: 9, dy: 0); c.line("M22 42H74M21 54H60M19 66H78", 0xa97b38, 1.6); solid("M38 80V58Q38 48 48 48Q58 48 58 58V80Z", 0x6b4520, 0x4a2e12, dx: 3); c.line("M8 78Q6 70 10 66M12 78Q14 72 12 68M86 80Q84 72 88 68", 0x8a9a4a, 2.2)

        case .shangdu:
            solid("M0 60Q24 46 48 54Q74 46 96 58V84Q48 92 0 84Z", 0x9ccb5d, 0x78a843, dx: 0, dy: 3); wall(4, 62, 88, 12, 0xd9b98a, 0xae8b58); for i in 0..<8 { c.box(4 + CGFloat(i) * 11.4, 58, 7, 6, 0.5, 0xd9b98a) }
            wall(26, 38, 44, 24, white, whiteShade); for x in [30, 40, 50, 60] as [CGFloat] { c.box(x, 45, 6, 17, 1, 0x2f7fd6) }; eaves(48, 40, 33, 13, 0x3fa58a, 0x277560); wall(36, 20, 24, 8, white, whiteShade); eaves(48, 22, 21, 12, 0x3fa58a, 0x277560); c.line("M48 10V4", Self.goldShade, 2.4); c.dot(48, 4, 2.6, Self.gold)
            for x in [16, 80] as [CGFloat] { solid("M\(x - 12) 78Q\(x - 11) 66 \(x) 64Q\(x + 11) 66 \(x + 12) 78Z", white, whiteShade, dx: 3); c.box(x - 3, 71, 6, 8, 1, Self.red); c.box(x - 12, 77, 24, 7, 1, whiteShade); c.box(x - 3, 77, 6, 7, 0, Self.red) }

        case .nanjingWall:
            ground(); wall(2, 44, 92, 40, brick, brickShade); for i in 0..<9 { c.box(2 + CGFloat(i) * 10.4, 38, 7, 7, 0.5, brick) }; for r in 0..<4 { let y = 52 + CGFloat(r) * 8; c.line("M4 \(y)H28M68 \(y)H88", brickShade, 1.1); c.line("M\(10 + CGFloat(r % 2) * 6) \(y)V\(y + 8)M\(74 + CGFloat(r % 2) * 6) \(y)V\(y + 8)", brickShade, 1.1) }
            for (r, k) in [(21, brickShade), (17, 0xb9bfc2), (12, 0x2e2018)] as [(CGFloat, UInt32)] { c.shape("M\(48 - r) 84V\(56 + 21 - r)Q\(48 - r) \(50 + 21 - r) 48 \(50 + 21 - r)Q\(48 + r) \(50 + 21 - r) \(48 + r) \(56 + 21 - r)V84Z", k) }; ball(10, 36, 8, Self.leaf, Self.leafShade); ball(86, 35, 9, Self.leaf, Self.leafShade); for x in [34, 62] as [CGFloat] { c.line("M\(x) 40V16", Self.bark, 2); c.shape("M\(x) 16H\(x + 14)L\(x + 10) 22L\(x + 14) 28H\(x)Z", Self.gold) }

        case .mutianyu:
            solid("M0 70Q14 34 32 38Q50 8 70 28Q86 30 96 60V86H0Z", 0x5fa04f, 0x417a38, dx: 0, dy: 3); for (x, y, r, k) in [(8, 74, 8, 0xe58a3a), (86, 70, 9, 0xd9592e), (22, 80, 9, 0x6fb35a), (70, 80, 9, 0xe5b03a), (50, 82, 8, 0xd9592e)] as [(CGFloat, CGFloat, CGFloat, UInt32)] { c.dot(x, y, r, k) }
            c.line("M4 60Q20 44 34 50Q50 56 58 38Q66 24 92 30", 0x8d8574, 12); c.line("M4 58Q20 42 34 48Q50 54 58 36Q66 22 92 28", 0xd6ccb4, 9); c.line("M4 54.4Q20 38 33 44Q48 49 55 34Q64 18 92 24", 0x8d8574, 2)
            for (x, y, w) in [(30, 24, 20), (64, 6, 18)] as [(CGFloat, CGFloat, CGFloat)] { wall(x, y + 5, w, 28, 0xd6ccb4, 0xa69b80); for i in 0..<4 { c.box(x + CGFloat(i) * (w - 3.4) / 3, y, 3.4, 6, 0.4, 0xd6ccb4) }; for k in [0.2, 0.6] as [CGFloat] { c.box(x + w * k, y + 13, 3.6, 7, 1.8, dark) } }

        case .pekingMan:
            solid("M0 86V46Q10 16 40 14Q78 8 90 40L96 86Z", 0xa3a08f, 0x77745f, dx: 5, dy: 3); c.shape("M12 86Q10 40 46 36Q84 38 84 86Z", 0x3a2c22)
            solid("M26 86Q26 66 40 62H52Q62 66 62 86Z", 0x9a6238, 0x6d4020, dx: 4); c.dot(44, 50, 12, 0xb98052); solid("M32 50Q31 36 45 36Q58 37 57 48Q50 43 32 50Z", 0x4a2f1c, 0x32200f, dx: 2); c.line("M36 48H52", 0x6d4020, 3); eye(40, 52, 1.5); eye(49, 52, 1.5); c.oval(44.6, 58, 5, 2.6, 0x8a5a34)
            c.line("M66 86L80 80M66 80L80 86", 0x714425, 4); c.shape("M73 60Q82 72 78 81H68Q63 72 70 70Q70 66 73 60Z", 0xf0592e); c.shape("M73 69Q78 75 76 81H70Q68 75 73 69Z", 0xffc23d); c.line("M58 70L68 74", 0x9a6238, 5)

        case .chengdeResort:
            solid("M0 50Q20 24 46 36Q72 16 96 44V60H0Z", 0x7fb08a, 0x5b8c6c, dx: 0, dy: 3); solid("M1 62Q48 52 95 62V82Q48 92 1 82Z", 0x57b7c6, 0x35909f, dx: 0, dy: 3); wall(22, 46, 52, 18, Self.red, Self.redShade); for x in [26, 38, 50, 62] as [CGFloat] { c.box(x, 50, 8, 14, 1, 0xf4dca8) }; eaves(48, 48, 37, 12); wall(28, 28, 40, 10, Self.red, Self.redShade); for x in [32, 42, 52] as [CGFloat] { c.box(x, 30, 7, 7, 1, 0xf4dca8) }; eaves(48, 30, 30, 13); c.box(18, 63, 60, 4, 1, 0xc9ced1)
            for (x, y) in [(14, 76), (36, 82), (62, 80), (84, 75)] as [(CGFloat, CGFloat)] { c.oval(x, y, 8, 2.6, Self.leaf); c.shape("M\(x - 4) \(y)Q\(x - 5) \(y - 5) \(x) \(y - 8)Q\(x + 5) \(y - 5) \(x + 4) \(y)Z", 0xf28ab2) }; for x in [7, 89] as [CGFloat] { c.line("M\(x) 64V50", Self.bark, 2.4); ball(x, 44, 8, Self.pine, Self.pineShade) }

        case .marcoPolo:
            solid("M1 70Q48 62 95 70V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3); solid("M0 56Q48 42 96 56V78H88Q88 64 79 64Q70 64 70 78H59Q59 60 48 60Q37 60 37 78H26Q26 64 17 64Q8 64 8 78H0Z", 0xd9d5c8, 0xa7a290, dx: 0, dy: 3); c.line("M0 55Q48 41 96 55", 0xa7a290, 3); c.line("M2 47Q48 33 94 47", 0xeae7dc, 3)
            // A stone lion on every post.
            for x in stride(from: 6, through: 90, by: 14) { let x = CGFloat(x), y = 53 - 13.4 * (1 - pow((x - 48) / 48, 2)); c.line("M\(x) \(y)V\(y - 12)", 0xd9d5c8, 4.4); c.oval(x, y - 14, 4, 4.4, 0xc3bda9); c.dot(x, y - 19, 4, 0xd9d5c8); c.dot(x - 1.4, y - 19.4, 0.7, dark); c.dot(x + 1.4, y - 19.4, 0.7, dark) }; c.line("M12 83H26M44 84H58M72 83H84", 0xd2f1fb, 1.6)

        case .grandLisboa:
            // A tower that opens like a golden lotus.
            c.oval(48, 86, 38, 4, 0x979fa6); for (d, k) in [("M34 74Q18 44 6 10Q32 22 44 66Z", 0xd3952a), ("M62 74Q78 44 90 10Q64 22 52 66Z", 0xb97a18), ("M38 76Q28 34 30 2Q50 22 52 72Z", 0xf0b83f), ("M58 76Q68 34 66 2Q46 22 44 72Z", 0xe0a22c), ("M40 78Q36 34 48 6Q60 34 56 78Z", 0xffd566)] as [(String, UInt32)] { c.shape(d, k) }; c.line("M48 14V74M33 12Q36 44 44 72M63 12Q60 44 52 72M12 18Q26 40 38 70M84 18Q70 40 58 70", 0x9a6410, 1.1)
            solid("M22 84Q24 68 48 68Q72 68 74 84Z", 0xf0b83f, 0xb97a18, dx: 6); for (x, y) in [(30, 80), (38, 75), (48, 73), (58, 75), (66, 80), (43, 81), (53, 81)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.2, 0xfff0b0) }

        case .cableway:
            for (x, h) in [(4, 34), (15, 24), (72, 28), (83, 40)] as [(CGFloat, CGFloat)] { c.box(x, 72 - h, 10, h, 1, 0x7f9fb2); c.box(x, 72 - h, 7, h, 1, 0xabc6d4); for j in 0..<3 { c.line("M\(x + 2) \(78 - h + CGFloat(j) * 7)H\(x + 5)", 0xffe9a8, 1.6) } }; solid("M1 72Q48 64 95 72V84Q48 92 1 84Z", 0xc9a368, 0x9f7c44, dx: 0, dy: 3); c.line("M12 79H28M48 81H64", 0xe9cf9c, 1.6); c.line("M0 8L96 22M0 12L96 26", 0x5a6369, 1.6)
            c.line("M40 15H56M48 17V30", 0x3f4a54, 3.4); c.dot(41, 14.6, 2.4, 0x3f4a54); c.dot(55, 16.6, 2.4, 0x3f4a54); c.box(24, 29, 48, 32, 5, Self.redShade); c.box(24, 29, 44, 32, 5, Self.red); for x in [28, 39, 50, 61] as [CGFloat] { c.box(x, 35, 8, 11, 1.4, glass) }; c.line("M26 51H68", Self.gold, 3)

        case .suzhouMuseum:
            solid("M1 66Q48 58 95 66V82Q48 92 1 82Z", 0x57b7c6, 0x35909f, dx: 0, dy: 3); for (x, y, w) in [(4, 44, 26), (66, 44, 26), (28, 34, 40)] as [(CGFloat, CGFloat, CGFloat)] { wall(x, y, w, 66 - y, white, whiteShade); c.line("M\(x) \(y)H\(x + w)M\(x) 65H\(x + w)", 0x5a656c, 2.4) }
            // Roofs folded from plain squares and triangles.
            solid("M4 44L10 32H24L30 44Z", 0x6d7a82, 0x4a555c, dx: 4); solid("M66 44L72 32H86L92 44Z", 0x6d7a82, 0x4a555c, dx: 4); solid("M28 34L36 22H60L68 34Z", 0x6d7a82, 0x4a555c, dx: 6); solid("M36 22L48 8L60 22Z", glass, glassShade, dx: 5); c.line("M48 9V34M36 22L48 34L60 22", 0x4a555c, 1.4); c.about(48, 50, turn: 45).box(40, 42, 16, 16, 0, 0x5a656c); c.about(48, 50, turn: 45).box(42, 44, 12, 12, 0, glass); c.box(12, 50, 9, 9, 0, 0x5a656c); c.box(75, 50, 9, 9, 0, 0x5a656c)
            for (x, w, h) in [(22, 12, 9), (34, 9, 13), (62, 14, 10)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x - w) 74L\(x - w * 0.2) \(74 - h)L\(x + w) 74Z", 0xa9a38f, 0x7c7664, dx: 3) }; c.line("M4 80H90", 0xc9ced1, 2)

        case .guangzhouOpera:
            for (x, h) in [(8, 40), (20, 52), (74, 58), (86, 44)] as [(CGFloat, CGFloat)] { c.box(x - 5, 64 - h, 10, h, 1, 0xb7ccd8) }; solid("M1 72Q48 64 95 72V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3)
            // Two boulders, smoothed by the river.
            solid("M4 74L10 48Q14 38 30 34L58 30Q66 32 66 42L62 74Z", 0xe4e8ea, 0xaab4ba, dx: 9, dy: 3); c.line("M10 48L34 54L58 31M34 54L30 74M34 54L64 52", 0x8d989f, 1.4); c.shape("M36 56L62 53L60 72H33Z", glassShade); c.shape("M38 58L52 56.4L46 71H36Z", glass); solid("M56 76L62 58Q68 50 80 52Q92 56 92 66L88 76Z", 0x6d7a82, 0x4a555c, dx: 5, dy: 3); c.line("M62 58L76 64L90 60M76 64L74 76", 0x9aa7ae, 1.3)

        case .hkTram:
            c.oval(48, 86, 45, 4, 0x979fa6); c.line("M4 85H92", 0x5a6369, 2.4); c.line("M0 6H96M48 16L36 6M48 16L60 6", 0x5a6369, 1.8); c.box(18, 14, 60, 68, 6, 0x1f6b45); c.box(18, 14, 55, 68, 6, 0x2f9a64); c.box(18, 42, 60, 8, 0, 0xf6e7c0); c.box(23, 20, 21, 18, 2, glass); c.box(47, 20, 21, 18, 2, glass); c.box(23, 53, 14, 16, 2, glass); c.box(40, 53, 16, 26, 2, glassShade); c.box(59, 53, 10, 16, 2, glass)
            c.box(36, 43.4, 24, 5.4, 1, 0x33302f); c.line("M40 46H56", 0xffc83d, 1.8); c.dot(27, 74, 3, 0xfff0a8); c.dot(66, 74, 3, 0xfff0a8); c.dot(32, 83, 4.4, 0x33302f); c.dot(64, 83, 4.4, 0x33302f); c.line("M48 53V79", 0x1f6b45, 1.4)

        case .mayFourth:
            solid("M1 74Q48 66 95 74V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3); c.oval(48, 76, 36, 7, 0xb9c0c4); c.oval(48, 74, 36, 7, 0xe0e4e6)
            // The wind of May, turning on itself.
            for i in 0..<9 { let y = 68 - CGFloat(i) * 7.4, w = 12 + 16 * sin(CGFloat(i) / 8 * .pi * 0.9 + 0.3); c.oval(48, y, w, 5.4, i % 2 == 0 ? 0xc22a20 : 0xe8463a); c.oval(48 - w * 0.12, y - 1.6, w * 0.8, 2.6, 0xf5786a) }; c.oval(48, 5, 7, 3, 0xe8463a); for x in [8, 88] as [CGFloat] { c.line("M\(x) 74V62", Self.bark, 2.4); ball(x, 57, 7, Self.leaf, Self.leafShade) }

        case .harbinStreet:
            c.shape("M30 88L40 62H56L66 88Z", 0xb9aa94); for i in 0..<4 { c.line("M\(38 - CGFloat(i) * 2.6) \(66 + CGFloat(i) * 6)H\(58 + CGFloat(i) * 2.6)", 0x8d7f69, 1.4) }; wall(2, 34, 34, 52, 0xf0cf8a, 0xcaa35a); wall(60, 28, 34, 58, 0xe7a79a, 0xbf7a6c); for (x, y) in [(7, 42), (17, 42), (27, 42), (7, 58), (17, 58), (65, 38), (75, 38), (85, 38), (65, 54), (75, 54), (85, 54)] as [(CGFloat, CGFloat)] { c.box(x - 1, y - 1, 8, 12, 3.6, white); c.box(x, y, 6, 10, 3, 0x5f8fae) }
            c.box(11, 72, 12, 14, 5, dark); c.box(72, 71, 12, 15, 5, dark); c.box(0, 32, 38, 4, 1, white); c.box(58, 26, 38, 4, 1, white); solid("M8 33Q8 16 20 13Q32 16 32 33Z", 0x3f9a7d, 0x276b56, dx: 4); c.line("M20 13V5", Self.goldShade, 2.4); solid("M68 27L77 8L86 27Z", 0x3f9a7d, 0x276b56, dx: 4); c.line("M48 78V48M43 50H53", 0x33302f, 2.6); c.dot(43, 47, 3.6, 0xfff0a8); c.dot(53, 47, 3.6, 0xfff0a8); for (x, y) in [(42, 20), (52, 30), (46, 38), (56, 14), (90, 14), (4, 18)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.6, 0xffffff) }

        case .zifeng:
            c.oval(48, 86, 38, 4, 0x979fa6); c.line("M48 24V2", 0x8d989f, 2.6); wall(20, 60, 20, 25, 0x9cc4dc, 0x6b9ab8); solid("M32 85V28L46 16L64 30V85Z", glass, glassShade, dx: 12, dy: 0); c.shape("M46 16L52 22V85H46Z", 0xe9f5fb); for y in stride(from: 34, through: 80, by: 6) { c.line("M34 \(y)L46 \(y - 4)L62 \(y)", 0x5f97b5, 1) }; c.box(66, 70, 16, 15, 1, 0xb7ccd8); for x in [12, 88] as [CGFloat] { ball(x, 78, 7, Self.leaf, Self.leafShade) }

        case .windowWorld:
            ground(); solid("M20 80Q28 62 31 40L34 12H38L41 40Q44 62 52 80H43Q41 70 36 70Q31 70 29 80Z", 0x8a6a52, 0x64493a, dx: 4, dy: 0); c.line("M27 62H45M30 44H42M36 12V4", 0x64493a, 2.6)
            c.dot(70, 34, 16, waterShade); c.dot(69, 33, 15, water); c.shape("M60 26Q68 20 74 26Q72 34 64 36Q58 32 60 26ZM72 38Q80 34 82 40Q78 46 73 45Z", Self.leaf); c.line("M54 34Q70 42 85 32M69 18Q60 34 70 49", 0xd2f1fb, 1.2); c.line("M70 50V56", 0x979fa6, 4); solid("M56 82L74 56L92 82Z", 0xeac27a, 0xbd9048, dx: 8, dy: 0); c.line("M62 74H86M67 66H81", 0xbd9048, 1.2); for (x, y) in [(12, 80), (52, 84)] as [(CGFloat, CGFloat)] { ball(x, y, 5, Self.leaf, Self.leafShade) }

        case .blackBear:
            ground(); solid("M20 84Q14 52 34 46H62Q82 52 76 84Z", 0x3b3638, 0x232021, dx: 7); c.line("M26 56Q14 66 22 78M70 56Q82 66 74 78", 0x3b3638, 11); c.dot(27, 16, 8, 0x3b3638); c.dot(69, 16, 8, 0x3b3638); c.dot(27, 17, 4, 0x6a5f5f); c.dot(69, 17, 4, 0x6a5f5f); c.oval(48, 30, 24, 21, 0x3b3638); c.oval(48, 38, 11, 8.4, 0xc9a988); c.oval(48, 34, 4.4, 3, 0x1d1a1b); c.line("M48 37V41M43 42Q48 46 53 42", 0x1d1a1b, 1.6); c.dot(38, 27, 2.6, white); c.dot(58, 27, 2.6, white); eye(38, 27, 1.9); eye(58, 27, 1.9)
            c.shape("M30 54Q48 72 66 54Q62 72 48 73Q34 72 30 54Z", 0xfbf3df); c.oval(34, 84, 9, 5, 0x232021); c.oval(62, 84, 9, 5, 0x232021)

        case .pangolin:
            ground(0xc9a76a, 0x9f8048); c.line("M34 70V82M58 70V82", 0x9a7a58, 7); solid("M4 80Q2 60 20 46Q40 26 62 40Q76 50 74 66Q52 76 34 72Q18 72 4 80Z", 0xa9733f, 0x7a4e24, dx: 4, dy: 3)
            for (x, y) in [(16, 62), (24, 53), (34, 45), (46, 41), (58, 45), (27, 64), (37, 57), (49, 53), (61, 56), (42, 67), (54, 65), (66, 65)] as [(CGFloat, CGFloat)] { c.shape("M\(x + 6) \(y - 5)Q\(x - 5) \(y - 5) \(x - 6) \(y + 3)Q\(x + 1) \(y + 6) \(x + 6) \(y + 4)Z", 0x7a4e24); c.shape("M\(x + 5) \(y - 4)Q\(x - 3) \(y - 4) \(x - 4.4) \(y + 2)Q\(x + 1) \(y + 4) \(x + 5) \(y + 3)Z", 0xd29a5c) }
            solid("M66 50Q78 48 84 60L93 74Q88 76 82 72Q70 74 66 66Z", 0xe0bf98, 0xb8926a, dx: 2); eye(80, 62, 1.7); c.dot(92, 74, 1.7, dark); c.oval(71, 58, 2.6, 3.6, 0xb8926a); for (x, y) in [(80, 86), (86, 82), (90, 87)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.3, dark) }

        case .whiteDolphin:
            solid("M1 66Q48 56 95 66V84Q48 92 1 84Z", water, waterShade, dx: 0, dy: 3); solid("M10 70Q12 32 44 22Q66 16 78 32L92 40Q92 45 84 45Q76 46 72 42Q54 42 40 56Q30 66 26 74L30 84Q20 80 16 74L4 78Q4 70 10 70Z", 0xfbc7cf, 0xe094a4, dx: 2, dy: 4); solid("M40 25Q42 12 54 10Q54 18 60 21Z", 0xf3aab7, 0xd9869a, dx: 2); solid("M54 42Q56 54 46 58Q46 48 48 44Z", 0xf3aab7, 0xd9869a, dx: 2); eye(73, 33, 2); c.line("M78 40Q84 42 90 42", 0xc96f85, 1.4)
            c.oval(20, 78, 18, 3.6, 0xd2f1fb); for (x, y, r) in [(6, 62, 2.4), (34, 68, 2.6), (12, 56, 1.8), (40, 74, 2)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0xd2f1fb) }; c.line("M54 78H70M76 74H88", 0xd2f1fb, 1.8)

        case .cloudedLeopard:
            c.line("M2 74H94", 0x714425, 9); c.line("M2 72.4H94", 0x9a6238, 5); ball(88, 62, 8, Self.leaf, Self.leafShade); ball(80, 58, 6, Self.leaf, Self.leafShade); c.line("M14 60Q2 66 8 88", 0xe0b878, 7); c.line("M8 74V76M8 82V84", 0x5a4632, 6); solid("M10 68Q8 46 30 44H58Q72 46 72 70H62V60H28V70H14Z", 0xe8c388, 0xbd9355, dx: 3, dy: 3)
            for (x, y, w) in [(20, 53, 6), (33, 51, 7), (47, 52, 7), (28, 60, 5), (42, 61, 4)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, w * 0.66, 0x5a4632); c.oval(x + 0.6, y + 0.4, w * 0.68, w * 0.4, 0xc49a5e) }; c.dot(57, 27, 5, 0xe8c388); c.dot(77, 27, 5, 0xe8c388); c.dot(57, 27, 2.6, 0x5a4632); c.dot(77, 27, 2.6, 0x5a4632); c.oval(67, 40, 15, 13.6, 0xe8c388); c.oval(67, 46, 7.6, 5, 0xfbf3df); c.shape("M64.6 42H69.4L67 45Z", 0xd9708a); eye(61, 38, 2.2); eye(73, 38, 2.2); c.line("M64 28V33M70 28V33M54 42L58 44M80 42L76 44", 0x5a4632, 1.8); c.line("M67 45Q65 48 62.6 47M67 45Q69 48 71.4 47", dark, 1.1)

        case .kiang:
            ground(0xc9c05a, 0x9c9238); legs([28, 36, 58, 66], 60, 22, 5, 0xf3e6cf); solid("M16 50Q18 38 34 38H58L70 20L78 16L80 22L90 34Q90 40 84 40L78 36L70 54Q68 64 56 64H28Q16 62 16 50Z", 0xb5703c, 0x854c22, dx: 3, dy: 0); c.shape("M22 60Q44 54 68 56Q62 66 52 65H30Z", 0xf3e6cf); c.shape("M76 36L69 53L63 56L68 40Z", 0xf3e6cf); c.oval(86, 37, 5, 4, 0xf3e6cf); c.line("M70 19L56 38", 0x4a2612, 5); c.line("M74 18L73 9M79 18L81 10", 0x854c22, 4); eye(80, 28); c.dot(88, 36, 1, dark); c.line("M17 46Q8 52 10 66", 0x4a2612, 3.4); for x in [28, 36, 58, 66] as [CGFloat] { c.line("M\(x) 81V83", 0x33302f, 5.4) }

        case .argali:
            solid("M0 86L16 70L44 76L70 66L96 80V88H0Z", 0xa3a9a0, 0x7a8078, dx: 4); legs([24, 32, 52, 60], 58, 20, 5, 0xe9dcc3); solid("M12 48Q14 34 30 34H54Q66 34 68 48Q66 62 54 63H26Q12 62 12 48Z", 0xb08a62, 0x80603c, dx: 4, dy: 3); c.oval(38, 62, 20, 3.4, 0xe9dcc3); solid("M56 44L62 26Q74 18 82 28L90 42Q88 50 80 48L74 44L66 58Z", 0xc9a57c, 0x99744a, dx: 3); c.oval(85, 44, 5, 4.4, 0xf3e6cf); eye(78, 33)
            // Horns that curl right round.
            c.line("M74 22Q58 4 48 22Q44 40 60 42Q68 40 66 32", 0x8a7350, 9); c.line("M74 22Q58 4 48 22Q44 40 60 42Q68 40 66 32", 0xcdb68a, 5.6); c.line("M62 10L61 15M53 12L56 16M46 22L51 23M47 32L52 30M54 40L57 36", 0x8a7350, 1.6)

        case .reeves:
            ground(); for (d, k) in [("M34 56Q14 44 2 4Q10 30 40 46Z", 0xe8dcb8), ("M34 58Q8 52 0 24Q12 44 38 50Z", 0xd6c08a)] as [(String, UInt32)] { c.shape(d, k) }; c.line("M8 24L13 21M12 32L17 28M17 39L22 34M23 45L28 40M5 36L8 33M11 44L15 40M19 50L22 46", 0x7a4a24, 2.2); c.line("M46 70L44 84M54 70L56 84", 0x8a7350, 2.8); solid("M30 52Q38 38 56 40Q72 42 74 56Q70 72 50 72Q34 70 30 52Z", 0xe5a83a, 0xb57a18, dx: 4, dy: 3)
            for (x, y) in [(40, 50), (50, 47), (60, 49), (45, 57), (55, 56), (66, 57), (50, 65), (60, 64)] as [(CGFloat, CGFloat)] { c.line("M\(x - 3) \(y)Q\(x) \(y + 3.4) \(x + 3) \(y)", 0x5a3415, 1.8) }; solid("M58 46L64 26H78L76 48Q68 54 58 46Z", white, whiteShade, dx: 2); c.line("M62 35H78", dark, 4.4); c.dot(71, 24, 9, white); c.line("M62 23H80", dark, 5); c.oval(73, 23, 3.4, 2.6, Self.red); eye(73, 23, 1.4); c.shape("M79 23L88 27L79 28Z", 0xb9b48a)

        case .bharal:
            solid("M0 88L10 66L34 72L54 58L78 68L96 88Z", 0x9aa3ab, 0x727b83, dx: 4); legs([28, 36, 54, 62], 52, 16, 4.4, white); c.line("M28 53V62M36 53V60M54 53V60M62 53V60", 0x4d545a, 4.4); solid("M16 42Q18 30 32 30H56Q68 30 70 42Q68 54 56 55H30Q16 54 16 42Z", 0x9fb0bd, 0x748896, dx: 3, dy: 0); c.line("M24 53H62", 0x4d545a, 3); c.oval(42, 56, 16, 2.6, white); solid("M58 40L62 22Q70 14 78 22L88 34Q87 40 80 39L74 36L68 50Z", 0x9fb0bd, 0x748896, dx: 3); c.oval(84, 36, 4.6, 3.6, white); eye(76, 27)
            c.line("M70 17Q66 4 52 8Q46 10 44 16", 0x6b5a40, 6.4); c.line("M70 17Q66 4 52 8Q46 10 44 16", 0xb39c72, 3.6); c.line("M74 17Q76 6 66 2", 0x6b5a40, 5)

        case .marmot:
            ground(); solid("M24 84Q18 52 36 40H60Q78 52 72 84Z", 0xc9935a, 0x996536, dx: 6); c.oval(48, 66, 16, 17, 0xefcf9c); c.dot(33, 16, 5, 0x996536); c.dot(63, 16, 5, 0x996536); solid("M27 30Q26 10 48 10Q70 10 69 30Q68 46 48 46Q28 46 27 30Z", 0xc9935a, 0x996536, dx: 3); c.oval(48, 14, 12, 5, 0x6d4524); c.oval(48, 36, 13, 8, 0xefcf9c); c.oval(48, 31, 4, 2.8, 0x33251c); c.box(44.6, 38, 3.2, 5.6, 0.8, white); c.box(48.2, 38, 3.2, 5.6, 0.8, white); eye(37, 25, 2.6); eye(59, 25, 2.6)
            c.line("M32 54Q36 62 44 60M64 54Q60 62 52 60", 0x996536, 6); c.oval(36, 84, 9, 4, 0x996536); c.oval(60, 84, 9, 4, 0x996536); for (x, k) in [(12, 0xffd93b), (84, 0xa678d8), (20, 0xf28ab2)] as [(CGFloat, UInt32)] { c.line("M\(x) 84V76", Self.leafShade, 1.6); c.dot(x, 75, 2.6, k) }

        case .sikaDeer:
            ground(); legs([30, 38, 56, 64], 58, 24, 4.4, 0xa8622e); solid("M18 50Q20 38 34 38H56L66 24L74 20L78 24L88 32Q88 38 82 38L76 37L70 52Q68 62 58 62H30Q18 60 18 50Z", 0xd0843f, 0x9f5a22, dx: 3, dy: 0); c.oval(44, 61, 18, 2.6, 0xfbeedd); for (x, y) in [(26, 46), (34, 43), (43, 43), (52, 43), (30, 52), (39, 50), (48, 50), (57, 50), (62, 42), (35, 57), (53, 57)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.9, 0xfff6e6) }; c.dot(18, 48, 4, 0xfbeedd); eye(77, 29); c.dot(87, 33, 1.5, dark); c.oval(67, 24, 5, 2.6, 0x9f5a22)
            c.line("M71 20Q62 14 62 2M63 12L54 8M75 20Q80 14 82 2M80 11L89 7", 0x7a5530, 3)

        case .whiteLangur:
            solid("M0 88V62L14 50L34 60L40 88Z", 0xc3bda9, 0x958f7a, dx: 5); solid("M96 88V56L80 48L64 60L58 88Z", 0xc3bda9, 0x958f7a, dx: 5); c.line("M66 74Q92 74 88 40Q86 26 78 30", 0x2f2b2d, 5); c.line("M88 44Q87 26 78 30", white, 5); solid("M28 86Q26 54 42 48H56Q72 54 70 86Z", 0x3b3638, 0x232021, dx: 5); c.line("M34 60Q26 72 36 80M64 60Q72 72 62 80", 0x2f2b2d, 7); solid("M30 48Q48 60 68 48L62 38H36Z", white, whiteShade, dx: 3)
            c.oval(49, 32, 15, 14, white); solid("M36 28L49 2L62 28Z", white, whiteShade, dx: 3); c.oval(49, 34, 10.6, 9.6, 0x3b3638); c.dot(45, 32, 2.6, 0xe5a83a); c.dot(53, 32, 2.6, 0xe5a83a); c.dot(45, 32, 1.3, 0x151313); c.dot(53, 32, 1.3, 0x151313); c.line("M46 39Q49 41 52 39", 0x8a8184, 1.4); ball(8, 60, 7, Self.leaf, Self.leafShade)

        case .spoonbill:
            solid("M1 76Q48 68 95 76V85Q48 92 1 85Z", water, waterShade, dx: 0, dy: 3); c.line("M42 60V82M52 60L54 82", 0x33302f, 2.8); solid("M8 58Q24 34 48 36Q66 36 66 50Q62 66 40 66Q22 66 8 58Z", white, whiteShade, dx: 3, dy: 4); c.line("M22 56Q38 60 52 50", whiteShade, 2); c.line("M58 46Q72 40 66 26Q64 18 70 16", white, 8); c.oval(60, 52, 6, 4, 0xf6dc8a); c.dot(71, 16, 7.4, white); c.shape("M66 10Q56 6 50 12Q58 11 65 16Z", 0xf6dc8a); c.shape("M70 11Q78 12 79 18L76 22L69 19Z", 0x2a2628); c.line("M76 19L86 40", 0x2a2628, 4); c.about(88, 45, turn: -24).oval(88, 45, 5, 7.4, 0x2a2628); c.about(88, 45, turn: -24).oval(87, 44, 2, 4, 0x5a5558); c.dot(72, 15, 1.4, 0xc8322a); c.line("M12 81H26M62 82H78", 0xd2f1fb, 1.6)

        case .lynx:
            c.oval(48, 85, 45, 5, 0xc3d3dc); c.oval(48, 83.4, 45, 5, 0xf1f6f8); solid("M24 84Q20 56 36 50H60Q76 56 72 84Z", 0xc9a47c, 0x997650, dx: 6); c.oval(48, 72, 12, 12, 0xf6ecdc); c.line("M34 68V83M62 68V83", 0xc9a47c, 9); for (x, y) in [(29, 62), (31, 72), (66, 60), (68, 70), (34, 78), (62, 77)] as [(CGFloat, CGFloat)] { c.oval(x, y, 1.8, 2.4, 0x5a4632) }
            for s in [-1, 1] as [CGFloat] { let x = 48 + s * 17; c.shape("M\(x - s * 9) 22L\(x + s * 2) 6L\(x + s * 5) 28Z", 0xc9a47c); c.shape("M\(x - s * 5) 21L\(x + s * 1) 12L\(x + s * 2) 25Z", 0x5a4632); c.line("M\(x + s * 2) 8L\(x + s * 4) 0", 0x2a2320, 3); c.shape("M\(48 + s * 18) 32L\(48 + s * 28) 50L\(48 + s * 12) 50Z", 0xf6ecdc); c.line("M\(48 + s * 20) 38L\(48 + s * 25) 48", 0x5a4632, 1.8) }
            c.oval(48, 34, 21, 18, 0xc9a47c); c.oval(48, 42, 10.6, 8, 0xf6ecdc); c.shape("M45 37H51L48 40.6Z", 0xc9708a); c.oval(39, 32, 4, 3.4, 0xf3c94a); c.oval(57, 32, 4, 3.4, 0xf3c94a); c.oval(39, 32, 1.5, 3, 0x151313); c.oval(57, 32, 1.5, 3, 0x151313); c.line("M48 40.6Q45 45 42 43.6M48 40.6Q51 45 54 43.6", dark, 1.3); c.line("M43 18V24M48 17V23M53 18V24", 0x5a4632, 2)

        case .beardedVulture:
            // Long wings over the peaks.
            solid("M10 88L34 62L48 74L66 56L92 88Z", 0x8496a6, 0x5f7080, dx: 5); c.shape("M34 62L26 71L34 69L40 73L41 68ZM66 56L58 64L66 63L74 68L74 65Z", white)
            // Each wing ends in its long feathers.
            for k in [-1, 1] as [CGFloat] { for (a, b) in [(46, 12), (47, 20), (46, 28), (43, 35), (38, 41)] as [(CGFloat, CGFloat)] { c.line("M\(48 + k * 26) \(28 + b * 0.16)L\(48 + k * a) \(b)", 0x3a302d, 4.4) }; c.shape("M\(48 + k * 5) 36Q\(48 + k * 18) 18 \(48 + k * 36) 18Q\(48 + k * 40) 32 \(48 + k * 30) 42Q\(48 + k * 18) 50 \(48 + k * 5) 52Z", 0x3a302d); c.shape("M\(48 + k * 5) 35Q\(48 + k * 18) 17 \(48 + k * 36) 17Q\(48 + k * 35) 28 \(48 + k * 26) 34Q\(48 + k * 16) 41 \(48 + k * 5) 43Z", 0x6b5c56) }
            solid("M42 50L48 72L54 50Z", 0x3a302d, 0x2a2220, dx: 3)
            solid("M38 38Q40 26 48 26Q56 26 58 38Q56 54 48 58Q40 54 38 38Z", 0xe79a4a, 0xb86a20, dx: 3); c.dot(48, 22, 8.4, 0xf7e3c4); c.line("M41 21H46M50 21H55", 0x231d1c, 3); c.dot(44.4, 21.4, 1.7, 0xf0c23d); c.dot(51.6, 21.4, 1.7, 0xf0c23d); c.dot(44.4, 21.4, 0.8, 0x151313); c.dot(51.6, 21.4, 0.8, 0x151313); c.shape("M45.6 23H50.4L48 30Z", 0x8a8f92); c.line("M46.6 29L46 34M49.4 29L50 34", 0x231d1c, 1.8)

        default: break
        }
    }
}
