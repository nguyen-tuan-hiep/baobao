import SwiftUI

/// Explore's landscapes, animals and crafts: the second set.
extension ExploreArt {
    func drawWonders(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let snow: UInt32 = 0xf7fafa, snowShade: UInt32 = 0xc9d8e2, ink: UInt32 = 0x33302f

        switch self {
        case .heavenLake:
            let rock: UInt32 = 0x8b9299, rockShade: UInt32 = 0x666e76
            solid("M2 60L14 34L24 42L36 20L48 34L60 16L72 38L82 30L94 60V80H2Z", rock, rockShade, dx: 7, dy: 0)
            for d in ["M36 20L43 28L38 33L34 29L29 33Z", "M60 16L67 29L61 27L57 31L53 26Z", "M14 34L19 38L15 43L10 42Z", "M82 30L87 42L82 40L78 41L76 35Z"] { c.shape(d, snow) }
            c.box(0, 66, 96, 22, 1, 0xa39a82)
            solid("M4 68Q6 54 48 54Q90 54 92 68Q90 82 48 82Q6 82 4 68Z", 0x2f86d0, 0x1f66ab, dx: 4, dy: 4)
            c.line("M20 63Q36 58 54 59M34 72H52M62 68H76", 0x86c4f2, 2.2)
            solid("M0 88V66Q8 70 12 78Q30 88 48 86Q68 88 84 78Q88 70 96 66V88Z", 0xa39a82, 0x7d7560, dx: 4, dy: 2)
            for (x, y) in [(12, 82), (24, 86), (74, 86), (86, 81)] as [(CGFloat, CGFloat)] { c.oval(x, y, 7, 2.6, Self.leaf) }

        case .taishan:
            let rock: UInt32 = 0x93a59b, rockShade: UInt32 = 0x6c8177
            c.dot(74, 20, 11, 0xffd9a0); c.dot(74, 20, 8, 0xff9a4d)
            solid("M0 88L22 44Q26 38 30 44L38 54L52 88Z", 0xa9b9b0, 0x869a90, dx: 7, dy: 0)
            solid("M14 88L38 34L44 22Q50 14 58 22L66 36L92 88Z", rock, rockShade, dx: 14, dy: 0)
            // The long stair to the gate below the summit.
            c.line("M50 88L46 74L54 62L48 50L51 40", 0xf0e6cf, 5); c.line("M47.5 82H52M46 74H50M50 66H54M49 58H53M47 50H51", 0xb9ab8b, 1.2)
            solid("M43 30H60V41H43Z", Self.red, Self.redShade, dx: 4, dy: 0); c.box(48.5, 33, 6, 8, 3, 0x5f1a15)
            solid("M44 23H59Q61 27 66 30Q51 34 37 30Q42 27 44 23Z", 0xf4b932, 0xcf8d1d, dx: 4)
            for (x, y, r) in [(22, 78, 6), (32, 70, 5), (70, 66, 5.5), (80, 80, 7), (64, 80, 5), (14, 84, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            for (x, y, w) in [(16, 58, 14), (82, 52, 13), (28, 63, 9)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, 3.6, 0xffffff) }

        case .everest:
            solid("M0 88L22 48Q25 44 28 48L48 88Z", 0x7f93ad, 0x5f7390, dx: 8, dy: 0); solid("M50 88L74 44Q77 40 80 44L96 72V88Z", 0x7f93ad, 0x5f7390, dx: 8, dy: 0)
            c.shape("M22 48Q25 44 28 48L33 58L28 55L24 60L17 57Z", snow); c.shape("M74 44Q77 40 80 44L86 54L81 53L76 58L68 55Z", snow)
            solid("M10 88L44 16Q49 8 54 16L88 88Z", 0x6b7f9c, 0x4c5f7d, dx: 17, dy: 0)
            solid("M44 16Q49 8 54 16L70 50L62 45L57 56L50 46L42 58L37 46L29 48Z", snow, snowShade, dx: 9, dy: 0)
            c.line("M49 13L52 34L46 44", 0xb3c6d4, 1.8)
            // Wind draws a plume of snow off the top.
            c.shape("M50 10Q66 4 84 12Q70 12 62 16Q56 18 52 15Z", 0xffffff)
            solid("M4 88Q20 76 36 82Q52 74 66 82Q82 76 94 88Z", snow, snowShade, dx: 3, dy: 3)
            for (x, h) in [(14, 0xff4b4b), (22, 0xffc800), (30, 0x58cc02), (38, 0x1cb0f6), (46, 0xffffff)] as [(CGFloat, UInt32)] { c.box(x, 71 + abs(x - 30) * -0.12 + 3, 5, 5.5, 0.6, h) }
            c.line("M10 70Q30 78 54 70", 0x8a7a68, 1.2)

        case .danxia:
            let bands: [(CGFloat, UInt32)] = [(0, 0xd8573a), (9, 0xf2b04a), (15, 0xe9793d), (23, 0xf6d98b), (29, 0xc4482f), (38, 0xf0a24a), (45, 0xd9643a)]
            for (d, dy) in [("M0 58Q14 32 28 36Q44 24 62 34Q80 28 96 54V88H0Z", 0), ("M0 88Q6 60 24 58Q40 44 58 58Q78 50 96 80V88Z", 22)] as [(String, CGFloat)] {
                let hill = SVGPath.cached(d)
                c.fill(hill, with: .color(Color(hex: 0xb8432c)))
                var inside = c; inside.clip(to: hill)
                for (y, hex) in bands { let y = 34 + dy + y; inside.line("M-4 \(y + 12)Q14 \(y - 4) 30 \(y + 2)Q48 \(y - 8) 64 \(y + 2)Q82 \(y - 4) 100 \(y + 14)", hex, 7) }
            }
            c.line("M12 60Q14 74 10 88M40 52Q40 70 46 88M70 58Q74 72 84 88", 0x9c3522, 1.5)

        case .stoneForest:
            let rock: UInt32 = 0xaab2b4, rockShade: UInt32 = 0x7b8689, far: UInt32 = 0xc2c9ca, farShade: UInt32 = 0x9aa4a6
            for d in ["M18 84L20 34L25 26L30 36L32 84Z", "M46 84L48 20L52 12L57 24L58 84Z", "M68 84L70 32L76 24L80 36L82 84Z"] { solid(d, far, farShade, dx: 4, dy: 0) }
            for d in ["M4 86L7 52L12 44L17 54L20 86Z", "M28 86L31 38L37 24L42 32L44 86Z", "M54 86L56 46L62 34L68 44L70 86Z", "M76 86L79 54L85 46L90 58L93 86Z"] { solid(d, rock, rockShade, dx: 5, dy: 0) }
            c.line("M10 56V80M35 40V60M37 66V82M61 48V64M63 70V82M84 58V80M31 50H40M57 56H66M8 66H15M80 68H88", rockShade, 1.7)
            solid("M0 88Q14 78 30 83Q48 77 66 83Q84 78 96 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 2)
            for (x, y, r) in [(24, 80, 5), (49, 80, 5.5), (73, 80, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .riceTerraces:
            solid("M8 40L30 16Q34 12 38 16L52 28L64 18Q68 15 72 18L90 40Z", 0x8fb3a8, 0x6b9389, dx: 6, dy: 0)
            // Paddies in steps, each brim curving with the hill.
            for (i, y) in [32, 41, 50, 59, 68, 77].enumerated() as EnumeratedSequence<[CGFloat]> {
                let x = 22 - CGFloat(i) * 4.4, lit: UInt32 = i % 2 == 0 ? 0xa8d65a : 0xf0cf5a, shade: UInt32 = i % 2 == 0 ? 0x7cb038 : 0xcca437
                solid("M\(x) \(y + 4)Q\(x + 16) \(y - 5) 46 \(y)Q74 \(y + 5) \(96 - x) \(y - 2)V88H\(x)Z", lit, shade, dx: 3, dy: 0)
                c.line("M\(x + 1) \(y + 4.4)Q\(x + 16) \(y - 4) 46 \(y + 1)Q74 \(y + 6) \(95 - x) \(y - 1)", i % 2 == 0 ? 0x5f8f2c : 0x9c7a26, 1.8)
                if i % 2 == 1 { c.line("M\(x + 12) \(y + 4)Q34 \(y + 1) 46 \(y + 5)", 0xc4ecf5, 2.4) }
            }
            solid("M60 48H76V57H60Z", 0xb0733f, 0x85522a, dx: 3, dy: 0); solid("M62 40H74L80 49H56Z", 0x6d7c87, 0x4f5c66, dx: 3)
            ball(22, 62, 5, Self.leaf, Self.leafShade); ball(82, 70, 5.5, Self.leaf, Self.leafShade)

        case .threeGorges:
            let near: UInt32 = 0x5d9b84, nearShade: UInt32 = 0x3f7863
            solid("M30 70L40 30Q46 22 52 32L66 70Z", 0xa8c5c4, 0x87a9aa, dx: 5, dy: 0)
            solid("M0 82V24Q8 8 18 14L30 34L36 52L44 82Z", near, nearShade, dx: 7, dy: 0); solid("M52 82L62 46L70 20Q78 6 88 14L96 26V82Z", near, nearShade, dx: 7, dy: 0)
            c.line("M10 26L14 44M20 36L24 56M8 54L12 70M76 26L74 44M86 32L88 52M68 52L70 66", nearShade, 2)
            solid("M0 78Q24 66 48 68Q72 66 96 78V88H0Z", 0x5fb6d6, 0x3b93b8, dx: 0, dy: 4)
            c.line("M8 83H24M66 80H82M38 73H50", 0xc6ebfa, 2)
            solid("M32 78L37 86H64L70 77L60 80H40Z", 0xf4f7f8, 0xc2ced4, dx: 3); c.box(42, 72, 18, 8, 1.4, 0xf4f7f8); c.line("M45 76H57", 0x3b7fb0, 2.6); c.box(50, 67, 5, 5, 1, Self.red)
            for (x, y) in [(20, 24), (74, 30)] as [(CGFloat, CGFloat)] { c.oval(x + 8, y + 14, 13, 3, 0xffffff) }

        case .tiger:
            let coat: UInt32 = 0xf49b3b, coatShade: UInt32 = 0xcb7220, cream: UInt32 = 0xfff3df
            c.line("M74 80Q92 80 88 62", coatShade, 8); c.line("M73.5 79Q90.5 79 87 62", coat, 5.4); c.line("M80 76L83 81M86 70L91 71", ink, 2.4)
            solid("M22 84Q20 54 38 48H60Q76 54 74 84Q72 88 48 88Q24 88 22 84Z", coat, coatShade, dx: 7)
            solid("M37 58Q48 52 59 58Q62 78 48 86Q34 78 37 58Z", cream, 0xe6d3b2, dx: 4)
            c.line("M25 64L32 66M24 72L31 73M71 64L64 66M72 72L65 73", ink, 2.6)
            ball(26, 14, 8, coat, coatShade); ball(70, 14, 8, coat, coatShade); c.dot(26, 15, 4, 0x6b3a14); c.dot(70, 15, 4, 0x6b3a14)
            solid("M18 34Q16 9 48 8Q80 9 78 34Q76 54 48 57Q20 54 18 34Z", coat, coatShade, dx: 7)
            c.oval(38, 43, 11, 9, cream); c.oval(58, 43, 11, 9, cream); c.oval(48, 50, 9, 5, cream); c.oval(36, 25, 6, 4, cream); c.oval(60, 25, 6, 4, cream)
            // Three bars and one down, as on the character for king.
            c.line("M42 11.500H54M43 16.500H53M44 21.500H52M48 11.500V21.5", ink, 2.4)
            c.line("M19 31L27 32M20 39L27 38M77 31L69 32M76 39L69 38", ink, 2.6)
            c.dot(37, 32, 3.4, ink); c.dot(59, 32, 3.4, ink); c.dot(38.2, 30.8, 1.1, 0xffffff); c.dot(60.2, 30.8, 1.1, 0xffffff)
            c.shape("M43.5 38H52.500Q51 43 48 43.500Q45 43 43.5 38Z", 0xe0707a); c.line("M48 43V46M42 47Q45.5 49.5 48 46Q50.5 49.5 54 47", ink, 1.7)
            c.oval(35, 84.5, 9, 4.6, coat); c.oval(61, 84.5, 9, 4.6, coat); c.line("M32 83V86.500M37 83V86.500M59 83V86.500M64 83V86.5", ink, 1.4)

        case .antelope:
            let coat: UInt32 = 0xdcb283, coatShade: UInt32 = 0xb48856, belly: UInt32 = 0xfbf4e6, dark: UInt32 = 0x4d4038
            solid("M2 88Q26 80 50 84Q74 80 94 88Z", 0xc9c26e, 0xa49d4c, dx: 3, dy: 2)
            c.line("M42 62V85M72 62L74 85", coatShade, 4.6); c.line("M36 62L34 85M66 62V85", coat, 5); c.line("M34 82.500V85M42 82.500V85M66 82.500V85M74 82.500V85", dark, 5)
            solid("M28 46Q42 40 62 44Q80 44 80 56Q80 68 66 69H42Q28 68 28 46Z", coat, coatShade, dx: 5, dy: 0); c.shape("M36 66Q54 60 74 66Q70 71 62 71H44Q38 71 36 66Z", belly)
            ball(80, 49, 4, belly, 0xddd0b8)
            solid("M28 54Q24 40 22 32L32 28Q40 38 46 46L42 58Z", coat, coatShade, dx: 3); c.shape("M27 48Q24 38 23 34L27 33Q31 42 36 50Z", belly)
            // Long upright horns.
            c.line("M26 24Q20 12 24 2M31 23Q29 11 35 2", 0x8a7362, 2.8)
            solid("M34 27Q31 20 24 22Q14 26 9 34Q9 40 16 39Q26 38 34 27Z", coat, coatShade, dx: 2); c.shape("M9 34Q9 40 16 39L20 32Q14 29 9 34Z", dark); c.dot(25, 28, 1.7, dark)
            solid("M33 26L42 22Q42 29 35 30Z", coat, coatShade, dx: 1)

        case .camel:
            let coat: UInt32 = 0xcf9a5e, coatShade: UInt32 = 0xa67340, wool: UInt32 = 0x9a6334
            solid("M0 88Q22 76 48 82Q74 74 96 88Z", 0xf0cd86, 0xd0a75c, dx: 3, dy: 2)
            c.line("M42 62V84M74 62L76 84", coatShade, 5.4); c.line("M36 62L35 85M68 62V85", coat, 5.8)
            c.line("M80 52Q88 58 85 68", coatShade, 3); c.dot(85, 69, 2.6, wool)
            solid("M30 56Q30 46 38 44Q42 24 49 25Q55 26 57 42Q62 24 69 25Q76 27 78 44Q84 50 82 60Q76 70 56 69Q34 70 30 56Z", coat, coatShade, dx: 5, dy: 2)
            c.shape("M42 32Q44 24.5 49 25Q53 25.5 55 33Q49 37 42 32Z", wool); c.shape("M62.5 32Q65 24.5 69 25Q74 26 76 34Q69 37 62.5 32Z", wool)
            solid("M36 60Q22 66 18 48Q16 34 18 26L27 27Q26 44 32 47Q38 46 40 48Z", coat, coatShade, dx: 3); c.shape("M19 46Q22 62 32 62Q30 68 24 64Q18 58 19 46Z", wool)
            solid("M28 26Q28 18 20 18Q10 19 5 26Q5 32 11 32Q20 34 28 30Z", coat, coatShade, dx: 2); c.shape("M18 18Q22 12 28 18Q28 23 24 22Z", wool); c.dot(18.5, 23, 1.7, 0x33241a); c.line("M6 28.500H12", 0x6e4726, 1.4)
            solid("M53 40H64L66 58H51Z", Self.red, Self.redShade, dx: 3); c.line("M52 54.500H65.500M53 44H64", Self.gold, 2)

        case .elephant:
            let hide: UInt32 = 0x9fb0bd, hideShade: UInt32 = 0x788b9a, ear: UInt32 = 0x8a9dab
            solid("M0 88Q24 79 48 83Q74 79 96 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 2)
            c.box(48, 62, 11, 23, 3, hideShade); c.box(74, 62, 10, 23, 3, hideShade)
            solid("M30 50Q32 24 60 23Q88 24 89 50V68H82Q74 70 62 69H40Q30 64 30 50Z", hide, hideShade, dx: 6, dy: 3)
            c.box(38, 60, 12, 26, 3, hide); c.box(66, 60, 11, 26, 3, hide)
            c.line("M39.5 84.500H40M44 84.500H44.500M48 84.500H48.500M68 84.500H68.500M72 84.500H72.5", 0xe9e4d8, 2.4)
            c.line("M88 44Q94 52 90 62", hideShade, 2.6)
            solid("M44 44Q46 22 28 20Q10 20 9 40Q9 50 13 55Q13 72 6 74Q2 76 5 80Q14 82 20 72Q22 66 22 58Q40 60 44 44Z", hide, hideShade, dx: 4, dy: 2)
            c.line("M12 60H19M12 66H19", hideShade, 1.5)
            solid("M32 26Q50 20 53 36Q54 52 42 57Q32 50 32 38Z", ear, 0x6e8291, dx: 4); c.dot(20, 38, 2.2, ink)
            c.line("M22 55Q20 64 13 65", 0xfbf6e8, 3.6)

        case .grapes:
            let green: UInt32 = 0xb9dc5a, greenShade: UInt32 = 0x86b030, purple: UInt32 = 0x9a63c4, purpleShade: UInt32 = 0x70409a
            c.line("M10 16Q40 6 86 14M48 11Q46 20 40 26M66 12Q68 18 68 26", Self.bark, 4)
            for (x0, n, lit, shade) in [(64, 4, purple, purpleShade), (36, 5, green, greenShade)] as [(CGFloat, Int, UInt32, UInt32)] {
                for r in 0..<(n + 1) { let k = min(n, n + 1 - r) - (r == 0 ? 1 : 0); for i in 0..<max(1, k) { ball(x0 + (CGFloat(i) - CGFloat(max(1, k) - 1) / 2) * 11, 32 + CGFloat(r) * 9.4, 6.4, lit, shade); c.dot(x0 + (CGFloat(i) - CGFloat(max(1, k) - 1) / 2) * 11 - 2, 30 + CGFloat(r) * 9.4, 1.5, 0xf4f8e0) } }
            }
            solid("M30 24Q14 30 8 20Q4 12 12 8Q18 0 26 6Q38 4 38 14Q38 22 30 24Z", Self.leaf, Self.leafShade); c.line("M14 13L30 17M24 9L25 21", Self.leafShade, 1.6)
            solid("M70 24Q64 14 72 8Q80 2 86 8Q94 12 91 20Q86 30 70 24Z", Self.leaf, Self.leafShade); c.line("M76 20L86 12", Self.leafShade, 1.6)

        case .puerTea:
            let tea: UInt32 = 0x7b4a2c, teaShade: UInt32 = 0x573119, china: UInt32 = 0xf8f6f0, chinaShade: UInt32 = 0xd6d2c6
            c.box(4, 80, 88, 8, 3, 0x8a5a35); c.box(4, 80, 88, 4.4, 2.2, 0xb98050)
            // A pressed cake of tea in its open wrapper.
            solid("M34 12L78 6L92 34L88 74L50 80L30 58Z", 0xf3e6c8, 0xd3c19a, dx: 4, dy: 3)
            c.dot(62, 43, 27, teaShade); c.dot(61, 42, 26.5, tea); c.dot(60, 41, 21, 0x86542f)
            c.line("M46 34Q50 31 53 32M57 24Q61 23 64 26M71 31Q74 35 73 39M74 48Q71 53 66 54M55 57Q50 54 47 49M54 41Q58 38 63 40M61 48Q64 46 67 47", teaShade, 1.7); c.line("M50 42L53 45M66 33L69 35M58 52L61 53", 0xc9a06b, 1.6)
            c.box(53, 62, 17, 10, 1.4, Self.red); c.line("M57 67H66", Self.gold, 2.6)
            c.oval(26, 80, 21, 4, chinaShade); c.oval(26, 79, 21, 4, china)
            solid("M9 58H43Q42 76 32 79H20Q10 76 9 58Z", china, chinaShade, dx: 5, dy: 0); c.oval(26, 58, 17, 5, chinaShade); c.oval(26, 58, 14.5, 3.8, 0xa8421f)
            c.line("M20 48Q16 43 20 38Q24 33 20 28M30 48Q26 43 30 38", 0xc8d6dc, 3)

        case .pekingOpera:
            let gold = Self.gold, teal: UInt32 = 0x2aa7a0
            // Two pheasant plumes over a headdress of pompoms.
            c.line("M32 24Q18 0 4 14M64 24Q78 0 92 14", 0xb0733f, 4); c.line("M29 17L24 14M21 9L18 13M67 17L72 14M75 9L78 13", 0xf3e0b8, 2.4)
            solid("M12 88Q12 70 34 68H62Q84 70 84 88Z", Self.red, Self.redShade, dx: 7); c.shape("M36 68L48 82L60 68Z", 0xffffff); c.line("M35 68L48 83L61 68", gold, 2.4); c.line("M20 80Q26 76 30 82M76 80Q70 76 66 82", gold, 2.2)
            solid("M22 40Q22 20 48 18Q74 20 74 40Z", teal, 0x1b7d78, dx: 6)
            solid("M27 40Q27 24 48 24Q69 24 69 40Q69 68 48 74Q27 68 27 40Z", 0xfff6ec, 0xe7d3c2, dx: 5)
            for (x, y) in [(24, 32), (31, 24), (39.5, 19.5), (48, 18), (56.5, 19.5), (65, 24), (72, 32)] as [(CGFloat, CGFloat)] { ball(x, y, 5, Self.red, Self.redShade) }
            for (x, y) in [(28, 36), (35, 30), (43, 27.5), (53, 27.5), (61, 30), (68, 36)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, gold) }
            // A painted face: red across the cheeks, black round the eyes.
            c.shape("M29 40Q36 36 46 44L45 58Q34 62 29.5 50Z", 0xe8525a); c.shape("M67 40Q60 36 50 44L51 58Q62 62 66.5 50Z", 0xe8525a)
            c.shape("M30 46Q34 36 45 47Q38 52 30 46Z", ink); c.shape("M66 46Q62 36 51 47Q58 52 66 46Z", ink)
            c.oval(38, 46.3, 2.8, 2, 0xffffff); c.oval(58, 46.3, 2.8, 2, 0xffffff); c.dot(38, 46.3, 1.4, ink); c.dot(58, 46.3, 1.4, ink)
            c.line("M30.5 40Q35 34 43 39M65.5 40Q61 34 53 39", ink, 2.6); c.shape("M42.5 63Q48 59.5 53.5 63Q48 68.5 42.5 63Z", 0xc3202c); c.dot(48, 37, 2.4, 0xe8525a)
            c.line("M23 42V66M73 42V66", gold, 2.4); c.dot(23, 67, 3, Self.red); c.dot(73, 67, 3, Self.red)

        case .sanxingdui:
            let bronze: UInt32 = 0x5fa08c, bronzeShade: UInt32 = 0x3d7667, deep: UInt32 = 0x28544a, foil: UInt32 = 0xf2bf45
            c.box(26, 82, 44, 7, 2, 0x8b7a63); c.box(26, 82, 44, 4, 1.8, 0xb5a285)
            // Ears like wings, and eyes that stand out on stalks.
            solid("M24 34L2 18Q0 40 10 54L25 58Z", bronze, bronzeShade, dx: 4); solid("M72 34L94 18Q96 40 86 54L71 58Z", bronze, bronzeShade, dx: 4)
            c.line("M8 28Q10 42 18 48M88 28Q86 42 78 48", deep, 2.2)
            solid("M22 26Q48 16 74 26L73 62Q66 80 48 82Q30 80 23 62Z", bronze, bronzeShade, dx: 7)
            solid("M40 22V6Q48 -1 56 6V22Z", bronze, bronzeShade, dx: 4); c.line("M44 18V9Q48 5 52 9V18", deep, 1.8)
            c.line("M25 34Q35 26 45 35M71 34Q61 26 51 35", deep, 4.4)
            for x in [34, 62] as [CGFloat] { solid("M\(x - 8) 39H\(x + 8)V49H\(x - 8)Z", foil, 0xc9912a, dx: 4); c.oval(x, 50, 8, 5.4, 0xc9912a); c.oval(x, 49.6, 6, 3.8, 0xffdf8a) }
            solid("M44 40H52L55 60Q48 64 41 60Z", bronze, bronzeShade, dx: 3); c.line("M42.5 60.500Q48 63.5 53.5 60.5", deep, 1.8)
            c.line("M28 67Q48 76 68 67", deep, 3); c.line("M29.5 66.500Q48 72.5 66.5 66.5", 0x9fd0bf, 1.4)

        default: break
        }
    }
}
