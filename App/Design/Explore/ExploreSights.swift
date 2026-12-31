import SwiftUI

/// Explore's buildings and landscapes: the third set.
extension ExploreArt {
    func drawSights(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let brick: UInt32 = 0xb0a48e, brickShade: UInt32 = 0x877c69, roof: UInt32 = 0x5d6b77, roofShade: UInt32 = 0x434f5a, water: UInt32 = 0x5fb6d6, foam: UInt32 = 0xc6ebfa

        switch self {
        case .pingyao:
            solid("M2 54H94V86H2Z", brick, brickShade, dx: 8, dy: 0); c.line("M2 52H94", brickShade, 5)
            for x in stride(from: 3.0, to: 92, by: 9) { c.box(x, 46, 6, 7, 0.8, brick) }
            c.line("M10 62H20M26 70H36M8 78H18M62 62H72M76 72H86M66 80H74", brickShade, 1.7)
            c.box(35, 60, 26, 26, 12, brickShade); c.shape("M38 86V72Q38 63 48 63Q58 63 58 72V86Z", 0x3b332c)
            solid("M26 34H70V47H26Z", Self.red, Self.redShade, dx: 6, dy: 0); c.line("M34 35V46M43 35V46M53 35V46M62 35V46", 0x7d211a, 2.2)
            solid("M26 26H70Q74 32 84 36Q48 42 12 36Q22 32 26 26Z", roof, roofShade, dx: 6)
            solid("M34 16H62V27H34Z", Self.red, Self.redShade, dx: 5, dy: 0); c.line("M41 17V26M48 17V26M55 17V26", 0x7d211a, 2)
            solid("M38 6H58Q62 13 74 18Q48 23 22 18Q34 13 38 6Z", roof, roofShade, dx: 5); c.line("M37 6H59", 0x7f8e9a, 2.6)
            for x in [22, 74] as [CGFloat] { c.line("M\(x) 37V41", 0x7a4a2a, 1.4); ball(x, 44, 3.6, 0xf0433a, 0xb9261f) }

        case .summerPalace:
            solid("M0 84Q10 46 46 44Q86 44 96 84Z", Self.leaf, Self.leafShade, dx: 5); for (x, y, r) in [(14, 68, 7), (24, 58, 7), (76, 60, 7), (86, 72, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            solid("M24 62H72L78 82H18Z", Self.marble, Self.marbleShade, dx: 6, dy: 0); c.line("M34 82L48 64L62 82", Self.marbleShade, 3); c.line("M24 70H72", Self.marbleShade, 1.6)
            // The Tower of Buddhist Incense, on eight sides.
            for (y, w) in [(48, 19), (34, 16), (20, 13)] as [(CGFloat, CGFloat)] {
                solid("M\(48 - w) \(y + 3)H\(48 + w)V\(y + 14)H\(48 - w)Z", Self.red, Self.redShade, dx: 5, dy: 0); c.line("M\(48 - w * 0.5) \(y + 5)V\(y + 14)M48 \(y + 5)V\(y + 14)M\(48 + w * 0.5) \(y + 5)V\(y + 14)", Self.gold, 1.6)
                solid("M\(48 - w + 3) \(y - 3)H\(48 + w - 3)Q\(48 + w) \(y + 2) \(48 + w + 7) \(y + 5)Q48 \(y + 10) \(48 - w - 7) \(y + 5)Q\(48 - w) \(y + 2) \(48 - w + 3) \(y - 3)Z", 0xf4b932, 0xcf8d1d, dx: 4); c.line("M\(48 - w - 6) \(y + 5)Q48 \(y + 10) \(48 + w + 6) \(y + 5)", 0x2f8f6b, 1.8)
            }
            solid("M48 4L62 18Q48 22 34 18Z", 0xf4b932, 0xcf8d1d, dx: 4); ball(48, 5, 3.2, Self.gold, Self.goldShade)
            c.box(0, 80, 96, 8, 2, water); c.line("M8 84H24M40 85H60M72 84H88", foam, 2)

        case .birdNest:
            let steel: UInt32 = 0xd5dde2, steelShade: UInt32 = 0x99a7b0, glow: UInt32 = 0xe2503f
            c.oval(48, 82, 46, 6, 0xa9cf7a)
            let bowl = SVGPath.cached("M2 46Q8 26 48 32Q88 26 94 46Q92 72 78 82H18Q4 72 2 46Z")
            c.fill(bowl, with: .color(Color(hex: glow))); c.oval(48, 41, 38, 9, 0xb33527)
            var web = c; web.clip(to: bowl)
            // Beams crossing every way, the near ones lighter.
            web.line("M-2 60L40 24M6 80L62 26M26 86L84 26M50 86L98 36M72 86L100 56M98 62L56 24M90 82L34 26M70 86L12 28M46 86L0 40M24 86L-4 58", steelShade, 3.4)
            web.line("M-2 52L30 86M10 34L44 86M30 30L68 86M52 30L88 84M74 28L98 66M98 50L64 86M86 32L52 86M66 30L30 86M44 32L10 80M22 30L-2 70", steel, 2.8)
            c.oval(48, 40, 34, 7.5, 0x7e2219); c.oval(48, 42, 25, 4.6, Self.leaf); c.line("M4 45Q10 28 48 33.500Q86 28 92 45", steel, 4.6); c.line("M13 41Q48 54 83 41", steel, 3)

        case .hukou:
            let mud: UInt32 = 0xd9a14b, mudShade: UInt32 = 0xb07a2c, rock: UInt32 = 0x86705a, rockShade: UInt32 = 0x5f4e3d, pale: UInt32 = 0xf4d897
            solid("M0 30Q20 22 48 26Q76 22 96 30V88H0Z", rock, rockShade, dx: 5, dy: 0)
            solid("M0 32Q24 26 48 30Q72 26 96 32L74 44V78H22V44Z", mud, mudShade, dx: 3, dy: 0)
            c.line("M10 34L30 42M34 32L40 42M62 32L56 42M86 34L66 42M48 32V42", pale, 2.6); c.line("M28 46V70M35 44V74M42 46V70M49 44V74M56 46V70M63 44V74M69 46V70", pale, 3)
            solid("M0 60L18 54L24 62L20 88H0Z", rock, rockShade, dx: 4); solid("M96 60L78 54L72 62L76 88H96Z", rock, rockShade, dx: 4); c.line("M4 68H14M6 78H16M82 66H92M80 78H88", rockShade, 1.7)
            solid("M16 80Q48 72 80 80L84 88H12Z", mud, mudShade, dx: 3)
            for (x, y, r) in [(26, 76, 7), (38, 73, 8), (50, 75, 9), (62, 73, 8), (71, 77, 6), (44, 80, 6), (57, 81, 6)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0xfbeccb) }
            c.line("M20 18Q48 -4 76 18", 0xff8a7a, 2.2); c.line("M23 20Q48 0 73 20", 0xffd86b, 2.2); c.line("M26 22Q48 4 70 22", 0x86cdf0, 2.2)

        case .crescentLake:
            let sand: UInt32 = 0xf3cb7c, sandShade: UInt32 = 0xd3a04c
            solid("M0 60Q22 20 40 14Q52 34 62 44L96 66V88H0Z", sand, sandShade, dx: 5, dy: 0); c.shape("M40 14Q36 34 48 48Q58 60 96 68L62 44Q52 34 40 14Z", sandShade)
            solid("M46 62Q66 30 80 28Q88 42 96 48V88H40Z", 0xf8d890, sandShade, dx: 3, dy: 0)
            solid("M0 70Q40 58 96 70V88H0Z", sand, sandShade, dx: 3, dy: 2)
            solid("M8 70Q22 92 58 86Q82 82 90 68Q70 78 50 77Q26 77 8 70Z", 0x3f9fd0, 0x2879a8, dx: 2, dy: 2); c.line("M28 79.500Q42 83 58 81", foam, 2)
            for (x, y, r) in [(14, 66, 4), (22, 70, 4.5), (78, 66, 4.5), (86, 63, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            c.box(36, 56, 32, 16, 1, Self.red); c.line("M42 58V71M49 58V71M56 58V71M62 58V71", 0x7d211a, 2)
            solid("M38 50H66L75 58Q52 62 29 58Z", roof, roofShade, dx: 5); c.box(44, 41, 16, 10, 1, Self.red); solid("M52 31Q54 38 66 43Q52 46 38 43Q50 38 52 31Z", roof, roofShade, dx: 4)

        case .gulangyu:
            solid("M0 78Q20 68 48 70Q78 68 96 78V88H0Z", water, 0x3b93b8, dx: 0, dy: 4)
            solid("M10 76Q12 50 34 40Q38 22 50 24Q60 26 62 42Q84 52 88 76Q48 86 10 76Z", Self.leaf, Self.leafShade, dx: 6, dy: 3)
            solid("M36 42Q34 18 50 14Q66 16 64 42Q50 48 36 42Z", 0xb9a58c, 0x8e7b64, dx: 6); c.line("M42 24Q50 28 58 23M40 34H50", 0x8e7b64, 1.8)
            // Villas with red roofs, and a piano for the island of music.
            for (x, y, w) in [(12, 58, 20), (66, 56, 20)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x) \(y)H\(x + w)V\(y + 18)H\(x)Z", 0xfff1da, 0xdcc6a2, dx: 3, dy: 0); solid("M\(x + 3) \(y - 8)H\(x + w - 3)L\(x + w + 3) \(y + 1)H\(x - 3)Z", 0xe0593f, 0xab3a26, dx: 3); for i in 0..<3 { c.box(x + 3 + CGFloat(i) * 5.5, y + 4, 3.4, 10, 1.7, 0x4f86a8) } }
            solid("M32 60Q34 48 46 50Q54 52 56 58Q64 58 66 64V74H32Z", 0x343a42, 0x1d2126, dx: 3, dy: 0); c.box(32, 68, 34, 5, 1, 0xffffff); for x in stride(from: 35.0, to: 64, by: 4) { c.box(x, 68, 1.8, 3, 0, 0x1d2126) }; c.line("M36 74V80M62 74V80", 0x1d2126, 3)
            c.line("M10 84H26M42 85H60M72 84H86", foam, 2)

        case .wudang:
            solid("M0 88L16 40Q20 34 24 40L46 88Z", 0x9ab9b2, 0x769690, dx: 6, dy: 0); solid("M54 88L76 38Q80 32 84 38L96 66V88Z", 0x9ab9b2, 0x769690, dx: 6, dy: 0)
            solid("M12 88L30 56L34 48H64L70 58L86 88Z", 0x7e9a86, 0x5a7763, dx: 12, dy: 0); c.line("M30 70L38 62M58 78L64 68M24 82L30 76", 0x5a7763, 2)
            solid("M28 42H68V51H28Z", brick, brickShade, dx: 5, dy: 0)
            // The Golden Hall, all of gilded bronze.
            solid("M34 28H62V42H34Z", 0xe0a02c, 0xb07716, dx: 5, dy: 0); c.line("M39 29V42M57 29V42", 0x8a5a10, 2); c.box(44, 32, 8, 10, 1, 0x7a4c0e)
            solid("M34 22H62Q66 26 74 28Q48 33 22 28Q30 26 34 22Z", Self.gold, Self.goldShade, dx: 5); solid("M38 16H58V22H38Z", 0xe0a02c, 0xb07716, dx: 4, dy: 0); solid("M40 8H56Q60 14 68 17Q48 21 28 17Q36 14 40 8Z", Self.gold, Self.goldShade, dx: 5); c.line("M39 8H57", 0xffe79a, 2.4)
            for (x, y, w) in [(18, 62, 17), (80, 58, 16), (40, 84, 22), (74, 80, 18)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, 4, 0xffffff) }

        case .jiayuguan:
            let mud: UInt32 = 0xdcb27a, mudShade: UInt32 = 0xb0854c
            solid("M0 50L20 30L34 44L54 24L74 42L88 30L96 38V70H0Z", 0x9db0c0, 0x7c91a3, dx: 5, dy: 0); c.shape("M20 30L26 36L21 40L15 35Z", 0xffffff); c.shape("M54 24L62 31L55 36L47 31Z", 0xffffff)
            c.oval(48, 86, 48, 4, 0xe9cd94)
            solid("M0 66H96V86H0Z", mud, mudShade, dx: 5, dy: 0); for x in stride(from: 1.0, to: 94, by: 8) { c.box(x, 61, 5, 6, 0.6, mud) }
            solid("M26 50H70L75 86H21Z", mud, mudShade, dx: 7, dy: 0); for x in stride(from: 26.0, to: 68, by: 8) { c.box(x, 45, 5, 6, 0.6, mud) }; c.shape("M40 86V72Q40 63 48 63Q56 63 56 72V86Z", 0x4a3524)
            for (y, w) in [(34, 16), (21, 13), (8, 10)] as [(CGFloat, CGFloat)] { solid("M\(48 - w) \(y + 3)H\(48 + w)V\(y + 13)H\(48 - w)Z", Self.red, Self.redShade, dx: 4, dy: 0); c.line("M\(48 - w * 0.5) \(y + 5)V\(y + 13)M48 \(y + 5)V\(y + 13)M\(48 + w * 0.5) \(y + 5)V\(y + 13)", 0x7d211a, 1.8); solid("M\(48 - w + 3) \(y - 3)H\(48 + w - 3)L\(48 + w + 7) \(y + 4)Q48 \(y + 8) \(48 - w - 7) \(y + 4)Z", 0x4f8f7a, 0x35695a, dx: 4) }

        case .chengyangBridge:
            solid("M0 78Q48 70 96 78V88H0Z", water, 0x3b93b8, dx: 0, dy: 4); c.line("M6 84H20M40 85H56M76 84H90", foam, 2)
            for x in [16, 48, 80] as [CGFloat] { solid("M\(x - 6) 62H\(x + 6)L\(x + 7.5) 82H\(x - 7.5)Z", brick, brickShade, dx: 3, dy: 0) }
            c.box(0, 58, 96, 6, 1, 0x7a4a2a); c.box(0, 44, 96, 15, 0, 0x5d3820); for x in stride(from: 3.0, to: 96, by: 7.5) { c.line("M\(x) 44V58", 0xb0733f, 2.2) }; c.line("M0 53H96", 0xb0733f, 2.4)
            solid("M0 38H96V46H0Z", roof, roofShade, dx: 3, dy: 3)
            for x in [16, 48, 80] as [CGFloat] {
                let k: CGFloat = x == 48 ? 1.15 : 0.9
                for (i, y) in [40, 31, 22].enumerated() as EnumeratedSequence<[CGFloat]> { let w = (17 - CGFloat(i) * 3.5) * k, y = y - (k > 1 ? CGFloat(i) * 1.5 : 0); solid("M\(x - w * 0.6) \(y - 7)H\(x + w * 0.6)L\(x + w) \(y)Q\(x) \(y + 4) \(x - w) \(y)Z", roof, roofShade, dx: 3); c.line("M\(x - w) \(y)Q\(x) \(y + 4) \(x + w) \(y)", 0xf4f1e8, 1.7) }
                let y: CGFloat = k > 1 ? 12 : 15; solid("M\(x) \(y - 9)L\(x + 7) \(y + 1)H\(x - 7)Z", roof, roofShade, dx: 2); c.line("M\(x) \(y - 13)V\(y - 8)", Self.gold, 2)
            }

        case .daliPagodas:
            let wall: UInt32 = 0xfbf5e6, wallShade: UInt32 = 0xd6cab0
            solid("M0 74L18 34L32 46L52 22L70 44L82 32L96 54V84H0Z", 0x7fa89c, 0x5c857a, dx: 6, dy: 0); c.shape("M52 22L60 32L53 37L45 31Z", 0xffffff)
            solid("M0 82Q48 72 96 82V88H0Z", Self.leaf, Self.leafShade, dx: 3, dy: 2)
            for (x, top, w, n, foot) in [(16, 38, 6, 7, 84), (80, 38, 6, 7, 84), (48, 12, 10, 12, 86)] as [(CGFloat, CGFloat, CGFloat, Int, CGFloat)] {
                solid("M\(x - w * 0.55) \(top)Q\(x) \(top - 6) \(x + w * 0.55) \(top)Q\(x + w * 1.2) \((top + foot) / 2) \(x + w) \(foot)H\(x - w)Q\(x - w * 1.2) \((top + foot) / 2) \(x - w * 0.55) \(top)Z", wall, wallShade, dx: w * 0.45, dy: 0)
                for i in 0..<n { let t = CGFloat(i) / CGFloat(n), y = top + 2 + t * (foot - top) * 0.78, v = w * (0.72 + 0.42 * sin(min(1, t * 1.4) * .pi * 0.55)); c.line("M\(x - v) \(y)H\(x + v)", 0xbfae8a, 1.8); if i % 2 == 1, w > 8 { c.box(x - 1.3, y + 1.5, 2.6, 2.6, 1, 0x7a6748) } }
                c.line("M\(x) \(top - 3)V\(top - 10)", Self.goldShade, 2.4); c.dot(x, top - 9, 2, Self.gold)
                c.box(x - w - 3, foot - 3, 2 * w + 6, 4, 1, wallShade)
            }

        case .kaiping:
            let wall: UInt32 = 0xe6d9bf, wallShade: UInt32 = 0xb9a98a
            solid("M0 78H96V88H0Z", 0xa8d65a, 0x7cb038, dx: 0, dy: 3); c.line("M6 82H30M62 82H90M12 86H40M58 86H84", 0x7cb038, 1.7)
            solid("M64 46H88V82H64Z", 0xd0b79a, 0xa48b6d, dx: 5, dy: 0); c.box(61, 42, 30, 5, 1, 0xb99f7f); for y in [52, 62, 72] as [CGFloat] { c.box(69, y, 4, 6, 0.6, 0x4a5d6b); c.box(79, y, 4, 6, 0.6, 0x4a5d6b) }; solid("M70 42Q76 32 82 42Z", 0xc97b5c, 0x9a5539, dx: 2)
            solid("M20 36H56V84H20Z", wall, wallShade, dx: 7, dy: 0); for y in [44, 54, 64] as [CGFloat] { for x in [26, 36, 46] as [CGFloat] { c.box(x, y, 4.6, 6.5, 0.6, 0x4a5d6b); c.line("M\(x - 1) \(y - 0.8)H\(x + 5.6)", wallShade, 1.5) } }; c.box(33.5, 73, 9, 11, 1, 0x5d3820)
            // The arcaded top a returning emigrant would add.
            c.box(14, 32, 48, 5, 1, wallShade); c.box(14, 32, 48, 3, 1, wall); solid("M18 20H58V32H18Z", wall, wallShade, dx: 5, dy: 0); for x in stride(from: 21.0, to: 54, by: 7.2) { c.shape("M\(x) 32V26Q\(x + 2.5) 21.5 \(x + 5) 26V32Z", 0x5b6d79) }; c.box(15, 17, 46, 4, 1, wall)
            solid("M28 17Q28 4 38 3Q48 4 48 17Z", 0xc97b5c, 0x9a5539, dx: 4); c.line("M38 4V-1", wallShade, 2.2); ball(19, 14, 3, wall, wallShade); ball(57, 14, 3, wall, wallShade); ball(10, 78, 7, Self.leaf, Self.leafShade)

        case .hongyadong:
            let wood: UInt32 = 0x9c4f28, woodShade: UInt32 = 0x6d3215, glow: UInt32 = 0xffc64d
            solid("M0 20L20 10L96 22V80H0Z", 0x5f7a5d, 0x445c43, dx: 5, dy: 0); c.box(0, 80, 96, 8, 1, 0x3f7fa8); c.line("M8 84H24M44 85H60M74 84H88", glow, 2)
            for (x, y, w, h) in [(6, 60, 84, 20), (12, 44, 66, 16), (22, 28, 58, 16), (32, 14, 34, 14)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) \(y)H\(x + w)V\(y + h)H\(x)Z", wood, woodShade, dx: 4, dy: 0)
                for u in stride(from: x + 4, to: x + w - 6, by: 8.6) { c.box(u, y + 6, 5, h - 8, 0.6, glow); c.line("M\(u + 2.5) \(y + 6)V\(y + h - 2)", woodShade, 1) }
                solid("M\(x + 2) \(y - 3)H\(x + w - 2)L\(x + w + 5) \(y + 4)H\(x - 5)Z", roof, roofShade, dx: 3); c.line("M\(x - 4) \(y + 4)H\(x + w + 4)", glow, 1.6)
            }
            solid("M49 0L66 12H32Z", roof, roofShade, dx: 4); c.line("M33 12H65", glow, 1.6)
            for (x, y) in [(5, 68), (91, 68), (8, 51), (83, 51), (18, 35), (85, 35)] as [(CGFloat, CGFloat)] { ball(x, y, 2.8, 0xf0433a, 0xb9261f) }

        case .chakaLake:
            // The lake is a mirror: the sky and hills again, upside down.
            c.box(2, 10, 92, 40, 4, 0x8fd0f2); c.box(2, 46, 92, 40, 4, 0xa9dcf4)
            solid("M2 50L18 32L32 42L50 26L66 42L80 34L94 50Z", 0x8a9fb8, 0x6b819c, dx: 5, dy: 0); c.shape("M50 26L57 33L51 37L44 32Z", 0xffffff); c.shape("M18 32L23 37L17 40L13 38Z", 0xffffff)
            c.shape("M2 50L18 66L32 58L50 72L66 58L80 64L94 50Z", 0x9db4c9); c.shape("M50 72L57 66L51 62L44 67Z", 0xdcecf5)
            for (x, y) in [(24, 20), (70, 18)] as [(CGFloat, CGFloat)] { c.oval(x, y, 12, 4, 0xffffff); c.oval(x + 3, y - 3, 7, 4, 0xffffff); c.oval(x, 98 - y - 4, 12, 3, 0xd6eef9) }
            solid("M0 88V80Q14 72 26 80Q40 74 52 82Q70 74 80 80Q90 76 96 82V88Z", 0xffffff, 0xcfdde6, dx: 3, dy: 3)
            c.line("M48 50V41", 0xe2503f, 4.6); c.dot(48, 37, 2.8, 0xf6cfa6); c.shape("M43 37Q48 31 53 37Z", 0xf2c14e); c.line("M48 51V59", 0xd98a80, 4); c.dot(48, 62, 2.4, 0xdec3ac); c.shape("M44.5 41L51.5 41L55 50H41Z", 0xe2503f)

        case .fanjingshan:
            let rock: UInt32 = 0xa99b88, rockShade: UInt32 = 0x7a6d5c
            solid("M0 88Q10 64 28 62Q48 54 68 62Q88 64 96 88Z", Self.pine, Self.pineShade, dx: 6, dy: 2)
            // A single pillar split in two, a temple on each half and a bridge between.
            solid("M26 80L28 40L26 26L32 20H45L46 40L44 80Z", rock, rockShade, dx: 5, dy: 0); solid("M51 80L50 40L52 20H64L70 26L69 44L72 80Z", rock, rockShade, dx: 5, dy: 0); c.line("M30 34H40M29 46H38M32 58H42M55 32H64M56 46H67M54 60H64", rockShade, 1.8)
            c.line("M44 25Q48 28 52 25", 0xd8c39a, 3); c.line("M44 21Q48 24 52 21", 0x7a4a2a, 1.2)
            for x in [36, 60] as [CGFloat] { c.box(x - 6, 12, 12, 9, 0.6, Self.red); c.box(x - 2, 14.5, 4, 6.5, 0.6, 0x5f1a15); solid("M\(x - 5) 5H\(x + 5)L\(x + 11) 13Q\(x) 16 \(x - 11) 13Z", roof, roofShade, dx: 3) }
            for (x, y, r) in [(26, 60, 5), (72, 58, 5), (47, 70, 5.5), (30, 28, 3), (67, 30, 3)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            for (x, y, w) in [(14, 66, 14), (82, 68, 14), (48, 80, 24), (20, 44, 9), (80, 42, 10)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, 4, 0xffffff) }

        case .fast:
            let dish: UInt32 = 0xc9d5dd, dishShade: UInt32 = 0x94a5b1
            for (x, h) in [(12, 40), (32, 32), (64, 32), (84, 40)] as [(CGFloat, CGFloat)] { solid("M\(x - 16) 62Q\(x) \(h - 14) \(x + 16) 62Z", Self.pine, Self.pineShade) }
            for x in [8, 34, 62, 88] as [CGFloat] { let y: CGFloat = x == 8 || x == 88 ? 60 : 46; c.line("M\(x - 3) \(y)L\(x) 8L\(x + 3) \(y)M\(x - 2) \(y - 14)H\(x + 2)", 0xe8eef2, 1.7); c.line("M\(x) 9L48 32", 0x5b6872, 1) }
            solid("M0 60Q48 44 96 60V74Q90 88 48 88Q6 88 0 74Z", Self.leaf, Self.leafShade, dx: 4, dy: 3)
            c.oval(48, 62, 43, 17, dishShade); c.oval(48, 61, 43, 17, 0xf4f8fa); c.oval(48, 62, 40, 14.5, dish); c.shape("M8 62Q48 40 88 62Q48 58 8 62Z", dishShade)
            c.line("M12 66Q48 84 84 66M22 60Q48 74 74 60M48 48V76M30 50Q24 62 34 75M66 50Q72 62 62 75M16 54Q12 62 20 69M80 54Q84 62 76 69", 0xf4f8fa, 1.2)
            solid("M42 30H54L51 38H45Z", 0xe2503f, 0xa8301f, dx: 2)

        case .putuoTemple:
            let white: UInt32 = 0xfaf3e3, whiteShade: UInt32 = 0xd3c6aa
            solid("M0 74Q14 40 34 38Q60 30 78 42Q92 52 96 74V88H0Z", Self.pine, Self.pineShade, dx: 5)
            solid("M12 58H84L88 86H8Z", white, whiteShade, dx: 8, dy: 0); for y in [63, 71, 79] as [CGFloat] { for x in stride(from: 16.0, to: 80, by: 10) { c.box(x, y, 4, 4.6, 0.5, 0xb3392c) } }
            solid("M24 24H72L75 60H21Z", 0xc9473a, 0x982c22, dx: 7, dy: 0); c.box(23, 22, 50, 4, 1, 0xf1d9a8)
            for y in [30, 38, 46, 53] as [CGFloat] { for x in stride(from: 27.0, to: 68, by: 7.6) { c.box(x, y, 3.6, 4, 0.5, 0xffe6b0) } }; for y in [28, 38, 48] as [CGFloat] { c.shape("M45 \(y + 6)V\(y)L48 \(y - 2)L51 \(y)V\(y + 6)Z", y == 38 ? 0x2f8f6b : Self.gold) }
            solid("M40 13H56V22H40Z", 0xc9473a, 0x982c22, dx: 3, dy: 0); solid("M48 3Q50 9 64 15Q48 18 32 15Q46 9 48 3Z", Self.gold, Self.goldShade, dx: 5); c.dot(48, 3, 2, 0xffe79a)
            for x in [15, 81] as [CGFloat] { c.box(x - 5, 49, 10, 9, 1, white); solid("M\(x - 3) 43H\(x + 3)L\(x + 8) 50H\(x - 8)Z", Self.gold, Self.goldShade, dx: 2) }
            for (x, y, r) in [(6, 82, 6), (90, 82, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }

        default: break
        }
    }
}
