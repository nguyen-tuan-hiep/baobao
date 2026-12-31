import SwiftUI

/// Explore's third helping of dishes, and more of its crafts, stages and festivals: the eighth set.
extension ExploreArt {
    func drawFlavors(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let white: UInt32 = 0xfafbfb, whiteShade: UInt32 = 0xd3dade, blue: UInt32 = 0x3a6fb5, chili: UInt32 = 0xd8362a, chiliShade: UInt32 = 0xa3211b, brown: UInt32 = 0xa8642f, brownShade: UInt32 = 0x7a4319, dark: UInt32 = 0x3f2c22
        let scallion: UInt32 = 0x6cc24a, scallionShade: UInt32 = 0x459431, gold: UInt32 = 0xf0b13f, goldDeep: UInt32 = 0xc9822a, skin: UInt32 = 0xf6d3b3, wood: UInt32 = 0xb07a48, woodShade: UInt32 = 0x80512a
        func plate(_ rim: UInt32 = 0x3a6fb5) { c.oval(48, 70, 45, 16, whiteShade); c.oval(48, 67, 45, 16, white); c.oval(48, 66, 38, 12.4, rim); c.oval(48, 66, 36.4, 11.4, 0xf1f4f5) }
        func bowl(_ lit: UInt32, _ shade: UInt32, _ soup: UInt32) { solid("M6 48H90Q88 78 62 84H34Q8 78 6 48Z", lit, shade, dx: 9, dy: 3); c.box(34, 82, 28, 5, 2, shade); c.oval(48, 48, 42, 13, lit); c.oval(48, 48, 38, 10.4, soup) }
        func steam(_ xs: [CGFloat], _ y: CGFloat) { for x in xs { c.line("M\(x) \(y)Q\(x - 5) \(y - 6) \(x) \(y - 11)Q\(x + 5) \(y - 16) \(x) \(y - 22)", 0xc4d0d6, 2.4) } }
        func pepper(_ x: CGFloat, _ y: CGFloat, _ turn: Double) { let k = c.about(x, y, turn: turn); k.shape("M\(x - 8) \(y - 2)Q\(x) \(y - 5) \(x + 9) \(y + 2)Q\(x) \(y + 4) \(x - 8) \(y + 2)Z", chili); k.line("M\(x - 8) \(y)L\(x - 11) \(y - 2)", scallionShade, 1.8) }
        func jar(_ lit: UInt32, _ shade: UInt32) { solid("M30 26H66L64 34Q86 44 82 66Q80 84 66 87H30Q16 84 14 66Q10 44 32 34Z", lit, shade, dx: 10, dy: 2) }
        func face(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { c.oval(x, y, r, r * 1.08, skin); c.dot(x - r * 0.4, y, r * 0.13, dark); c.dot(x + r * 0.4, y, r * 0.13, dark); c.oval(x - r * 0.55, y + r * 0.35, r * 0.2, r * 0.13, 0xf09a94); c.oval(x + r * 0.55, y + r * 0.35, r * 0.2, r * 0.13, 0xf09a94); c.oval(x, y + r * 0.55, r * 0.2, r * 0.1, chili) }

        switch self {
        case .kungPao:
            plate(); for (x, y) in [(26, 62), (38, 66), (52, 67), (66, 63), (32, 54), (46, 57), (60, 55), (40, 46), (53, 46)] as [(CGFloat, CGFloat)] { c.box(x - 6, y - 6, 13, 12, 3.6, brownShade); c.box(x - 6, y - 6, 11, 10, 3.4, gold) }
            for (x, y) in [(33, 62), (47, 50), (58, 64), (68, 57), (45, 67)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4.4, 3, 0xf7dfae); c.line("M\(x - 3) \(y)H\(x + 3)", goldDeep, 0.9) }; pepper(34, 48, -30); pepper(62, 48, 25); pepper(52, 61, -12); pepper(24, 56, 60); for (x, y) in [(42, 54), (56, 52), (28, 66), (70, 65)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, scallion); c.dot(x, y, 1, 0xdff3cf) }; steam([40, 56], 36)

        case .twiceCooked:
            plate(chili); for (x, y, t) in [(28, 60, -24), (44, 64, 10), (62, 62, 28), (36, 50, 16), (54, 50, -18), (68, 53, 8)] as [(CGFloat, CGFloat, Double)] { let k = c.about(x, y, turn: t); k.box(x - 11, y - 5, 22, 10, 3, 0x9c4a2b); k.box(x - 11, y - 5, 22, 6.4, 3, 0xf4d2ae); k.box(x - 11, y - 1.6, 22, 2.6, 0, 0xc9694a) }
            for (x, y, t) in [(38, 58, -50), (56, 58, 40), (26, 52, 20), (48, 44, 0), (70, 62, -30)] as [(CGFloat, CGFloat, Double)] { let k = c.about(x, y, turn: t); k.box(x - 9, y - 2, 18, 4, 2, scallionShade); k.box(x - 9, y - 2, 18, 2.2, 1, scallion) }; pepper(44, 55, 20); pepper(62, 45, -20); steam([38, 58], 34)

        case .laziji:
            plate(gold); for (i, p) in [(22, 62), (34, 67), (48, 69), (62, 67), (74, 61), (28, 55), (42, 59), (57, 59), (68, 53), (35, 48), (50, 50), (60, 45), (45, 41)].enumerated() { let (x, y) = (CGFloat(p.0), CGFloat(p.1)); if i % 3 == 1 { ball(x, y, 6, gold, goldDeep) } else { pepper(x, y, Double(i * 47 % 180) - 90) } }
            for (x, y) in [(38, 55), (55, 65), (64, 60), (30, 62)] as [(CGFloat, CGFloat)] { ball(x, y, 4.6, gold, goldDeep) }; for i in 0..<12 { c.dot(24 + CGFloat(i * 29 % 49), 46 + CGFloat(i * 17 % 24), 1, 0xfbeec4) }; steam([40, 56], 32)

        case .doubanjiang:
            jar(brown, brownShade); c.oval(48, 26, 20, 6, brownShade); c.oval(48, 25, 16, 4.4, chiliShade); c.oval(48, 24.4, 13, 3.2, chili); c.box(30, 48, 36, 26, 2, chili); c.box(32.4, 50.4, 31.2, 21.2, 1, 0xfbeec4)
            pepper(46, 61, -20); for (x, y) in [(39, 55), (56, 56), (55, 66)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4, 2.8, 0xd8a55c); c.line("M\(x - 2.4) \(y)H\(x + 2.4)", brownShade, 0.9) }; c.line("M58 24L80 6", wood, 4); pepper(18, 88, 10); c.oval(80, 88, 5, 3, 0xd8a55c)

        case .zhajiangmian:
            bowl(white, whiteShade, 0xf6e3b4); c.line("M10 58Q48 72 86 58", blue, 2.4); for i in 0..<6 { let y = 42 + CGFloat(i) * 2.4; c.line("M\(16 + CGFloat(i % 2) * 4) \(y)Q34 \(y - 5) 48 \(y)Q64 \(y + 5) \(80 - CGFloat(i % 2) * 4) \(y)", i % 2 == 0 ? 0xf3cf80 : 0xe3b45e, 2) }
            solid("M36 46Q34 36 48 35Q62 36 60 46Q56 52 48 52Q39 52 36 46Z", 0x6b3a1e, 0x48230f, dx: 3); c.dot(44, 41, 2, 0xa8642f); c.dot(52, 44, 2.2, 0xa8642f); for i in 0..<5 { let x = CGFloat(i) * 3; c.line("M\(18 + x) \(47 - x * 0.7)L\(27 + x) \(42 - x * 0.6)", scallion, 2); c.line("M\(66 + x) \(38 + x * 0.6)L\(75 + x * 0.6) \(45 + x * 0.3)", i % 2 == 0 ? 0xf28ab2 : 0xffffff, 2) }; c.line("M58 34L84 8M64 37L91 14", woodShade, 2.6)

        case .shengjian:
            solid("M4 58Q48 50 92 58L86 78Q48 90 10 78Z", 0x4d5358, 0x2f3438, dx: 5, dy: 3); c.oval(48, 58, 44, 13, 0x6d757a); c.oval(48, 58, 40, 11, 0x3b4145)
            for (x, y) in [(28, 48), (48, 45), (68, 48), (19, 58), (39, 60), (59, 60), (78, 58)] as [(CGFloat, CGFloat)] { c.oval(x, y + 5, 10.5, 5, goldDeep); solid("M\(x - 11) \(y + 3)Q\(x - 10) \(y - 9) \(x) \(y - 10)Q\(x + 10) \(y - 9) \(x + 11) \(y + 3)Q\(x) \(y + 9) \(x - 11) \(y + 3)Z", 0xfdf6e6, 0xe0cfa9, dx: 3); c.line("M\(x - 4) \(y - 6)Q\(x) \(y - 2) \(x + 4) \(y - 6)", 0xe0cfa9, 1.2); c.line("M\(x - 1) \(y - 8)L\(x + 1) \(y - 6)M\(x + 3) \(y - 3)L\(x + 5) \(y - 4)", scallionShade, 1.6); c.dot(x - 5, y - 2, 0.9, dark); c.dot(x + 1, y - 1, 0.9, dark) }; steam([34, 62], 32)

        case .youtiao:
            for (x, y, t) in [(42, 40, -24), (54, 46, -14)] as [(CGFloat, CGFloat, Double)] { let k = c.about(x, y, turn: t); k.box(x - 9, y - 34, 11, 72, 5.5, goldDeep); k.box(x - 9, y - 34, 9, 71, 4.5, gold); k.box(x + 1, y - 35, 11, 72, 5.5, goldDeep); k.box(x + 1, y - 35, 8, 71, 4, gold); for j in 0..<5 { k.line("M\(x - 6) \(y - 24 + CGFloat(j) * 12)L\(x - 2) \(y - 20 + CGFloat(j) * 12)M\(x + 4) \(y - 27 + CGFloat(j) * 12)L\(x + 8) \(y - 23 + CGFloat(j) * 12)", 0xf9d886, 1.8) } }
            // Soy milk goes with it.
            solid("M56 62H92Q90 82 80 86H68Q58 82 56 62Z", white, whiteShade, dx: 4); c.oval(74, 62, 18, 6, white); c.oval(74, 62, 15.4, 4.4, 0xfff3d6); c.line("M60 71Q74 77 88 71", blue, 2)

        case .vinegarFish:
            c.oval(48, 66, 46, 19, whiteShade); c.oval(48, 63, 46, 19, white); c.oval(48, 63, 40, 14.5, 0x8a3f1c); solid("M12 60Q22 44 44 44Q62 44 72 56L88 45Q86 58 90 70L72 64Q60 74 42 74Q20 73 12 60Z", 0xc98a4a, 0x93592a, dx: 3, dy: 3)
            c.line("M30 50Q36 60 30 69M42 48Q48 60 42 71M54 49Q60 59 54 70", 0x8a3f1c, 2.4); c.dot(21, 57, 3, white); c.dot(20.6, 57, 1.5, dark); c.line("M34 55L48 50M44 62L58 57M38 66L50 63", 0xf9e08a, 1.8); c.line("M36 58L46 61M52 53L60 60", scallion, 2); steam([36, 58], 36)

        case .saltedDuck:
            plate(); for i in 0..<6 { let x = 24 + CGFloat(i) * 9.4, y = 60 - CGFloat([0, 4, 6, 6, 4, 0][i]); solid("M\(x - 7) \(y + 7)Q\(x - 8) \(y - 12) \(x + 1) \(y - 15)Q\(x + 9) \(y - 12) \(x + 8) \(y + 7)Z", 0xfbe9d2, 0xe0bf98, dx: 2); c.line("M\(x - 7) \(y + 5)Q\(x - 7) \(y - 12) \(x + 1) \(y - 14)", 0xf3cf9a, 2.6); c.line("M\(x + 1) \(y - 6)V\(y + 5)", 0xe7a996, 2) }
            for (x, y) in [(20, 68), (34, 73), (62, 73), (76, 68)] as [(CGFloat, CGFloat)] { c.oval(x, y, 5, 2.4, scallionShade); c.oval(x - 1, y - 1, 4, 2, scallion) }; c.shape("M48 70L50 74L54 74L51 77H45L42 74L46 74Z", chili); solid("M74 34Q88 34 88 42Q88 50 81 50Q74 50 74 42Z", white, whiteShade, dx: 2); c.oval(81, 37, 7, 2.4, dark)

        case .beggarChicken:
            c.oval(48, 82, 44, 6, 0x9aa3a8); solid("M6 74Q2 44 26 34L36 44L30 56L40 66L34 80Q14 86 6 74Z", 0xb98a5c, 0x8a6038, dx: 4); solid("M90 74Q95 44 70 34L62 46L68 58L58 68L64 80Q84 86 90 74Z", 0xb98a5c, 0x8a6038, dx: 4); solid("M18 72Q16 50 48 46Q80 50 78 72Q48 86 18 72Z", 0x6f9a4a, 0x4d7430, dx: 4); c.line("M48 48L30 74M48 48V80M48 48L66 74", 0x4d7430, 1.6)
            solid("M26 64Q26 40 46 38Q68 38 70 62Q60 74 46 73Q32 73 26 64Z", 0xd98a3a, 0xa85c1c, dx: 5, dy: 3); solid("M60 52Q74 44 82 50L88 46L87 53L91 57L84 57Q76 66 64 62Z", 0xd98a3a, 0xa85c1c, dx: 2); c.line("M36 48Q42 44 50 46", 0xf3bd78, 3); c.line("M34 58Q44 66 56 60", 0xa85c1c, 2); steam([38, 54], 30)

        case .tangyuan:
            bowl(chili, chiliShade, 0xfbeed0); c.line("M12 58Q48 72 84 58", Self.gold, 2.4); for (x, y) in [(28, 47), (44, 43), (60, 44), (71, 49), (38, 52), (54, 52)] as [(CGFloat, CGFloat)] { ball(x, y, 8, 0xffffff, 0xdfe3e2); c.oval(x - 2.6, y - 3, 2, 1.4, 0xffffff) }
            // One opened to its black sesame.
            c.dot(54, 52, 8, 0xffffff); c.dot(54, 52.6, 5, 0x2f2a2c); c.dot(52.6, 51, 1.4, 0x6a6166); for (x, y) in [(34, 41), (52, 39), (66, 42)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.2, 0xf2a03a) }; steam([36, 58], 32)

        case .oysterOmelette:
            plate(chili); solid("M14 62Q16 48 32 48Q44 40 58 47Q76 44 82 58Q84 72 62 73Q48 78 34 73Q14 74 14 62Z", 0xf6c64e, 0xd3952a, dx: 3, dy: 3); for (x, y) in [(28, 58), (42, 54), (56, 60), (70, 57), (40, 67), (60, 69)] as [(CGFloat, CGFloat)] { c.oval(x, y, 7, 4.6, 0x70777b); c.oval(x - 0.6, y - 0.8, 5.6, 3.4, 0xd9dcd6); c.oval(x - 1.6, y - 1, 2, 1.2, 0xffffff) }
            for (x, y) in [(34, 51), (50, 50), (50, 66), (66, 65), (24, 66), (75, 63)] as [(CGFloat, CGFloat)] { c.line("M\(x - 3) \(y)L\(x + 3) \(y - 2)", scallionShade, 2.4) }; c.line("M22 60Q34 72 48 60Q62 50 76 64", chili, 2.4); steam([38, 58], 36)

        case .tsampa:
            bowl(0x9a5a34, 0x6d3a1c, 0xe8d0a0); solid("M14 48Q28 22 48 22Q68 22 82 48Q48 60 14 48Z", 0xead3a4, 0xc7a66c, dx: 6, dy: 3); for i in 0..<14 { c.dot(26 + CGFloat(i * 31 % 45), 34 + CGFloat(i * 7 % 13), 1, 0xb58f55) }; c.line("M9 60Q48 76 87 60", Self.gold, 2.6)
            // Kneaded by hand into lumps.
            for (x, y, r) in [(72, 82, 8), (86, 84, 7), (14, 84, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0xd9b67c, 0xb08a4e) }; c.line("M34 14Q38 26 36 34", 0xd2a13a, 1.8); for i in 0..<5 { c.oval(33 + CGFloat(i % 2) * 5, 8 + CGFloat(i) * 3.6, 2.4, 3.2, 0xe5b84c) }

        case .milkTea:
            c.oval(48, 80, 42, 8, whiteShade); c.oval(48, 77.6, 42, 8, white); c.oval(48, 77, 26, 4.4, whiteShade); c.line("M72 46Q92 44 88 58Q85 70 68 68", whiteShade, 6); c.line("M72 46Q91 44 87 57Q84 68 68 67", white, 3.6); solid("M14 38H76Q76 68 62 76H28Q14 68 14 38Z", white, whiteShade, dx: 8, dy: 2); c.oval(45, 38, 31, 9, white); c.oval(45, 38, 27.6, 7, 0xc98d5a); c.oval(42, 37, 18, 3.6, 0xdda878)
            c.line("M17 50Q45 62 73 50", chili, 2.4); c.line("M20 55Q45 66 70 55", chili, 1.2); steam([36, 54], 26); c.line("M10 82L30 78", 0xaab4ba, 3)

        case .daHongPao:
            solid("M20 82Q8 58 26 46Q30 34 48 34Q66 34 70 46Q88 58 76 82Z", 0x8c4a2e, 0x623019, dx: 9, dy: 2); c.line("M74 54Q92 46 90 34", 0x8c4a2e, 7); c.line("M22 54Q4 50 8 66Q12 76 22 72", 0x623019, 5); c.oval(48, 35, 18, 5, 0x623019); solid("M32 34Q34 25 48 25Q62 25 64 34Z", 0x8c4a2e, 0x623019, dx: 4); c.dot(48, 22, 4, 0x8c4a2e)
            c.box(34, 52, 28, 20, 2, chili); c.line("M42 57H54M48 55V69M41 69L48 60L55 69", Self.gold, 2); c.oval(48, 86, 34, 3.4, 0x9aa3a8); for (x, y, t) in [(14, 86, -20), (24, 90, 14), (74, 90, -10), (84, 86, 30)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: t).oval(x, y, 7, 2, 0x4a5a2c) }

        case .shaoxingWine:
            jar(0x6b4a34, 0x46301f); solid("M28 12Q48 4 68 12L72 28Q48 34 24 28Z", chili, chiliShade, dx: 5); c.line("M25 27Q48 34 71 27", Self.gold, 3); c.about(48, 60, turn: 45).box(35, 47, 26, 26, 2, chili); c.line("M40 54H56M42 60H54M48 50V70M41 67H55", Self.gold, 2.2)
            c.oval(82, 82, 12, 3, whiteShade); solid("M70 70H94Q93 82 87 85H77Q71 82 70 70Z", white, whiteShade, dx: 3); c.oval(82, 70, 12, 3.6, white); c.oval(82, 70, 10, 2.6, 0xd58a2c)

        case .dongba:
            // A long page of pictures that are words.
            solid("M4 22H88L92 74H8Z", 0xf0dfb6, 0xcdb47c, dx: 5, dy: 3); c.line("M10 48H88M34 25L36 71M61 25L64 71", 0x9a7a48, 1.4); let ink: UInt32 = 0x3b3028
            c.dot(20, 35, 6, 0xe0452f); c.line("M20 25V27M20 43V45M10 35H12M28 35H30M13 28L14.5 29.5M27 28L25.5 29.5M13 42L14.5 40.5M27 42L25.5 40.5", 0xe0452f, 1.6); c.line("M39 43L47 28L55 43M44 34L47 37L50 34", ink, 2); c.line("M66 41Q70 37 74 41Q78 45 82 41M66 35Q70 31 74 35Q78 39 82 35", blue, 2)
            c.dot(22, 54, 3, ink); c.line("M22 57V64L17 70M22 64L27 70M14 60H30", ink, 2); c.line("M41 68V58H53V68M41 58L39 53M53 58L56 53L59 56M44 58V54", 0xa8642f, 2); c.line("M76 70V56M76 62L70 56M76 60L82 54M71 54L70 56M82 52V54", scallionShade, 2.2)

        case .guzheng:
            solid("M4 60L78 14L93 34L20 84Z", 0x9c5a30, 0x6b3718, dx: 3, dy: 6); c.shape("M9 60L77 18L88 33L21 78Z", 0xd29a5c); for i in 0..<9 { let t = CGFloat(i) / 8; c.line("M\(11 + t * 10) \(60 + t * 16)L\(77 + t * 10) \(19 + t * 13)", 0xfaf2dc, 0.9); let k = 0.28 + t * 0.34, x = 11 + t * 10 + 66 * k, y = 60 + t * 16 - (41 + t * 3) * k; c.shape("M\(x - 2) \(y + 2.6)L\(x) \(y - 3)L\(x + 2) \(y + 2.6)Z", dark) }
            c.line("M10 60L21 78M76 19L88 33", 0x6b3718, 3); c.line("M20 80V90M84 38V52", 0x6b3718, 4); for (x, y) in [(38, 20), (54, 10)] as [(CGFloat, CGFloat)] { c.oval(x - 3, y + 8, 3.4, 2.6, chili); c.line("M\(x) \(y + 8)V\(y - 3)Q\(x + 5) \(y - 1) \(x + 6) \(y + 4)", chili, 1.8) }

        case .qipao:
            c.line("M48 12Q48 5 53 6M30 20L48 12L66 20", 0x8b969d, 2.6); solid("M40 14H56L68 22L74 36L64 40L61 34Q58 46 66 58Q71 74 70 88H26Q25 74 30 58Q38 46 35 34L32 40L22 36L28 22Z", chili, chiliShade, dx: 7, dy: 0); c.line("M41 15Q48 20 55 15", Self.gold, 2.6); c.line("M48 18Q56 24 62 34M23 35L32 39M73 35L64 39M27 87H69", Self.gold, 1.8); c.line("M61 88Q61 76 63 68", Self.gold, 1.6)
            for (x, y, r) in [(42, 66, 5), (54, 52, 4), (40, 44, 3.4), (53, 78, 4)] as [(CGFloat, CGFloat, CGFloat)] { for k in 0..<5 { let a = Double(k) * 1.257; c.dot(x + r * 0.7 * cos(a), y + r * 0.7 * sin(a), r * 0.55, 0xffd3dc) }; c.dot(x, y, r * 0.36, Self.gold) }; c.dot(51, 21, 1.6, Self.gold); c.dot(57, 28, 1.6, Self.gold)

        case .yangge:
            // A dancer with a fan and a long red sash.
            solid("M36 52H60L66 72L58 86H52L48 74L44 86H38L30 72Z", 0x3a9d6b, 0x27734c, dx: 4); solid("M34 34H62L64 56H32Z", 0xf28ab2, 0xc95c88, dx: 4); c.line("M36 38L18 26M60 38L80 28", 0xf28ab2, 7); c.line("M32 54H64", chili, 5); c.line("M34 55Q8 58 14 76Q18 86 6 88M62 55Q88 60 82 76Q78 84 92 86", chili, 4); face(48, 22, 11); solid("M36 20Q36 8 48 8Q60 8 60 20Q48 13 36 20Z", dark, 0x261a14, dx: 2); c.dot(38, 12, 4, chili); c.dot(58, 12, 4, chili)
            for (x, y, t) in [(14, 20, -40), (84, 22, 40)] as [(CGFloat, CGFloat, Double)] { let k = c.about(x, y, turn: t); k.shape("M\(x) \(y + 8)L\(x - 13) \(y - 6)Q\(x) \(y - 18) \(x + 13) \(y - 6)Z", Self.gold); k.line("M\(x) \(y + 8)L\(x - 6) \(y - 10)M\(x) \(y + 8)V\(y - 12)M\(x) \(y + 8)L\(x + 6) \(y - 10)", goldDeep, 1.2) }; c.line("M39 87H45M51 87H57", chili, 4)

        case .huangmei:
            solid("M30 46H66L80 88H16Z", 0x8fc3ea, 0x5f98c4, dx: 6); solid("M36 44H60L62 66H34Z", 0xfde3ea, 0xe6b4c4, dx: 3); c.line("M34 50Q18 60 22 78M62 50Q80 54 80 36", 0x8fc3ea, 8); c.shape("M17 74L28 76L25 90L12 88Z", white); c.line("M42 45L48 54L54 45", blue, 2.4); c.line("M34 66H62", blue, 3); face(48, 28, 13)
            solid("M33 28Q32 10 48 10Q64 10 63 28Q58 18 48 19Q38 18 33 28Z", dark, 0x261a14, dx: 2); for (x, y) in [(36, 13), (48, 8), (60, 13)] as [(CGFloat, CGFloat)] { c.dot(x, y, 4, 0xf28ab2); c.dot(x, y, 1.6, Self.gold) }; c.line("M34 24V36M62 24V36", Self.gold, 1.6)
            // A round silk fan.
            c.line("M80 38V24", wood, 2.4); c.dot(80, 16, 12, wood); c.dot(80, 16, 10.4, 0xfff6e0); c.line("M74 20Q80 16 84 10M80 16L86 18", scallionShade, 1.4); c.dot(84, 10, 2.6, 0xf28ab2); c.dot(76, 15, 2.2, 0xf28ab2)

        case .cantoneseOpera:
            // Pheasant plumes, pompons and a painted face.
            c.line("M36 22Q24 0 4 12M60 22Q72 0 92 12", 0xb07a3a, 4); for t in 0..<4 { let k = CGFloat(t); c.dot(29 - k * 6.4, 11 - k * 1.4 + (t == 3 ? 5 : 0), 1.6, dark); c.dot(67 + k * 6.4, 11 - k * 1.4 + (t == 3 ? 5 : 0), 1.6, dark) }; solid("M16 88Q18 64 48 62Q78 64 80 88Z", 0x2f7fd6, 0x1f5aa0, dx: 6); c.line("M34 64L48 82L62 64", Self.gold, 4); c.dot(27, 78, 5, Self.gold); c.dot(69, 78, 5, Self.gold)
            c.oval(48, 46, 19, 21, 0xfdeee4); c.oval(38, 45, 8, 9, 0xf0708a); c.oval(58, 45, 8, 9, 0xf0708a); c.oval(39, 44, 4, 2, white); c.oval(57, 44, 4, 2, white); c.dot(39.5, 44, 1.8, dark); c.dot(56.5, 44, 1.8, dark); c.line("M33 38L43 40M63 38L53 40", dark, 2.4); c.oval(48, 58, 3.6, 2, chili); solid("M26 34Q28 16 48 14Q68 16 70 34Q48 24 26 34Z", chili, chiliShade, dx: 4); c.line("M28 32Q48 22 68 32", Self.gold, 2.6)
            for (x, y) in [(24, 32), (33, 20), (48, 14), (63, 20), (72, 32)] as [(CGFloat, CGFloat)] { ball(x, y, 4.6, 0xfafbfb, 0xc7d6e0) }; c.dot(48, 22, 3, 0x3fd0e0); c.line("M24 38V56M72 38V56", Self.gold, 2); c.dot(24, 58, 2.6, chili); c.dot(72, 58, 2.6, chili)

        case .naadam:
            c.oval(48, 84, 45, 5, 0x78a843); c.oval(48, 82.4, 45, 5, 0x9ccb5d)
            // Horse and rider at full stretch.
            c.line("M26 62L10 74M32 64L22 80M62 62L78 74M66 58L86 64", 0x6d3a1c, 5); solid("M22 52Q36 46 58 50L74 34L88 42L86 48L78 48L70 62Q46 70 24 64Z", 0x9a5a34, 0x6d3a1c, dx: 4, dy: 2); c.line("M22 54Q10 50 4 58", 0x4a2612, 5); c.line("M74 34L62 48", 0x4a2612, 5); c.dot(80, 41.6, 1.3, dark); c.line("M75 35L76 29", 0x6d3a1c, 2.4)
            c.line("M46 50L54 62", 0x33302f, 5); solid("M36 28H52L54 52H36Z", blue, 0x28508a, dx: 3); c.line("M36 46H54", Self.gold, 3); c.line("M50 34L68 42", blue, 5); c.dot(45, 20, 8, skin); solid("M35 19Q36 9 45 8Q54 9 55 19Z", chili, chiliShade, dx: 2); c.line("M45 8V4", Self.gold, 2.4); c.dot(49, 21, 1.1, dark); c.line("M10 88V60M10 60Q18 58 24 62Q18 66 10 66", chili, 1.6)

        case .clayZhang:
            c.box(14, 78, 68, 9, 2, woodShade); c.box(14, 78, 68, 6, 2, wood); solid("M24 78Q22 52 40 48H56Q74 52 72 78Z", chili, chiliShade, dx: 5); c.line("M40 49L48 60L56 49", Self.gold, 2.6); face(48, 32, 16); solid("M31 30Q31 13 48 13Q65 13 65 30Q58 22 48 22Q38 22 31 30Z", dark, 0x261a14, dx: 2); c.dot(30, 20, 6, dark); c.dot(66, 20, 6, dark); c.line("M26 24H34M62 24H70", chili, 3)
            // A fat carp in the child's arms.
            solid("M24 66Q34 54 52 57Q62 58 66 64L76 57Q74 66 77 74L66 70Q56 78 42 76Q28 75 24 66Z", 0xf2a03a, 0xcf7317, dx: 3); c.dot(32, 65, 2.2, white); c.dot(31.6, 65, 1.1, dark); c.line("M42 61Q45 66 42 72M49 60Q52 66 49 73M56 61Q59 66 56 72", 0xcf7317, 1.6); c.dot(31, 60, 5, skin); c.dot(64, 73, 5, skin)

        case .torch:
            for (x, y, h) in [(48, 86, 52), (18, 88, 34), (78, 88, 34)] as [(CGFloat, CGFloat, CGFloat)] { let w = h * 0.12; solid("M\(x - w * 0.7) \(y)L\(x - w) \(y - h)H\(x + w)L\(x + w * 0.7) \(y)Z", wood, woodShade, dx: 3, dy: 0); for t in [0.25, 0.55, 0.85] as [CGFloat] { c.line("M\(x - w) \(y - h * t)H\(x + w)", 0xf0dfb6, 2) }
                let f = y - h, r = h * 0.3; c.shape("M\(x) \(f - r * 2.2)Q\(x + r * 1.5) \(f - r * 0.8) \(x + r * 0.9) \(f)Q\(x) \(f + r * 0.5) \(x - r * 0.9) \(f)Q\(x - r * 1.4) \(f - r * 0.7) \(x - r * 0.5) \(f - r * 1.3)Q\(x - r * 0.3) \(f - r) \(x) \(f - r * 2.2)Z", 0xf0592e); c.shape("M\(x) \(f - r * 1.5)Q\(x + r) \(f - r * 0.5) \(x + r * 0.5) \(f)Q\(x) \(f + r * 0.3) \(x - r * 0.5) \(f)Q\(x - r * 0.8) \(f - r * 0.6) \(x) \(f - r * 1.5)Z", 0xffb52e); c.oval(x, f - r * 0.3, r * 0.28, r * 0.5, 0xfff0a8) }
            for (x, y) in [(28, 26), (66, 20), (34, 40), (64, 42), (10, 34), (88, 34)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.6, 0xff9a3a) }

        case .weiqi:
            solid("M4 58L48 34L92 58L48 84Z", 0xe8bb6a, 0xb98838, dx: 0, dy: 5); c.shape("M4 58L48 84V91L4 65Z", 0xc9964a); c.shape("M92 58L48 84V91L92 65Z", 0xa87830); for i in 1..<7 { let t = CGFloat(i) / 7; c.line("M\(4 + 44 * t) \(58 - 24 * t)L\(48 + 44 * t) \(84 - 26 * t)M\(4 + 44 * t) \(58 + 26 * t)L\(48 + 44 * t) \(34 + 24 * t)", 0x7a5526, 0.9) }
            for (i, j, d) in [(2, 3, 1), (3, 3, 0), (4, 3, 1), (3, 4, 1), (4, 4, 0), (3, 2, 0), (5, 4, 1), (2, 5, 0), (5, 2, 0)] as [(Int, Int, Int)] { let a = CGFloat(i) / 7, b = CGFloat(j) / 7, x = 4 + 44 * a + 44 * b, y = 58 - 24 * a + 25 * b; c.oval(x, y + 1, 5, 3.2, d == 1 ? 0x14181b : 0xb9c1c5); c.oval(x, y - 0.6, 5, 3.2, d == 1 ? 0x363d42 : 0xffffff) }
            for (x, d) in [(18, 1), (78, 0)] as [(CGFloat, Int)] { solid("M\(x - 14) 22Q\(x - 14) 38 \(x) 38Q\(x + 14) 38 \(x + 14) 22Z", 0x9a5a34, 0x6d3a1c, dx: 3); c.oval(x, 22, 14, 5, 0x6d3a1c); for (u, v) in [(-6, 22), (0, 21), (6, 22), (-2, 24), (4, 24)] as [(CGFloat, CGFloat)] { c.oval(x + u, v, 4, 2.4, d == 1 ? 0x363d42 : 0xffffff) } }

        case .yunjin:
            c.box(6, 12, 84, 8, 4, woodShade); c.box(6, 12, 84, 5, 2.5, wood); solid("M14 18H82V74Q70 82 58 76Q46 70 34 77Q22 83 14 76Z", 0x8e2a4a, 0x651a32, dx: 6, dy: 3); c.line("M18 22V74M78 22V74", Self.gold, 1.6)
            for (x, y, k) in [(34, 34, 0xffc83d), (62, 34, 0x5fc6c0), (48, 50, 0xf28ab2), (32, 64, 0x5fc6c0), (64, 64, 0xffc83d)] as [(CGFloat, CGFloat, UInt32)] { c.dot(x - 5, y, 5, k); c.dot(x + 5, y, 5, k); c.dot(x, y - 4, 6, k); c.line("M\(x - 7) \(y + 6)H\(x + 7)M\(x - 5) \(y)Q\(x) \(y - 6) \(x + 4) \(y)Q\(x + 2) \(y + 3) \(x) \(y)", 0x8e2a4a, 1.5); c.line("M\(x + 8) \(y + 4)Q\(x + 13) \(y + 5) \(x + 14) \(y)", k, 1.8) }
            solid("M56 86L64 80H88L92 86L88 91H64Z", wood, woodShade, dx: 3); c.line("M68 85.6H84", Self.gold, 3)

        default: break
        }
    }
}
