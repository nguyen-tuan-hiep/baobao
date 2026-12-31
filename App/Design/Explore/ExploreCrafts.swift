import SwiftUI

/// Explore's festivals, crafts and arts: the second set.
extension ExploreArt {
    func drawCrafts(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let ink: UInt32 = 0x33302f

        switch self {
        case .lionDance:
            let coat: UInt32 = 0xf0433a, coatShade: UInt32 = 0xb9261f, fur: UInt32 = 0xfff6e4, furShade: UInt32 = 0xe0cfae
            solid("M60 40Q92 42 92 72L88 82H62Z", coat, coatShade, dx: 5, dy: 0); c.line("M66 52Q80 52 90 64M66 64Q78 64 90 76", Self.gold, 3.4)
            for (x, y) in [(66, 80), (76, 80), (86, 80)] as [(CGFloat, CGFloat)] { ball(x, y, 5.5, fur, furShade) }
            c.box(28, 74, 9, 12, 2, Self.gold); c.box(50, 74, 9, 12, 2, Self.gold); c.box(80, 80, 8, 6, 2, Self.gold); c.box(26, 84, 12, 4, 2, ink); c.box(49, 84, 12, 4, 2, ink); c.box(78, 85, 12, 3, 1.5, ink)
            for (x, y) in [(10, 48), (12, 60), (20, 70), (76, 48), (74, 60), (66, 70), (32, 75), (44, 77), (56, 75)] as [(CGFloat, CGFloat)] { ball(x, y, 7, fur, furShade) }
            solid("M10 40Q12 12 43 11Q74 12 76 40Q76 58 62 66Q43 72 24 66Q10 58 10 40Z", coat, coatShade, dx: 7)
            c.shape("M16 56Q43 48 70 56Q66 70 43 72Q20 70 16 56Z", 0x6e1712); c.box(24, 53, 38, 5, 2, 0xffffff); c.oval(43, 67, 12, 4, 0xff8f8f)
            solid("M12 48Q43 40 74 48Q76 54 70 56Q43 50 16 56Q10 54 12 48Z", Self.gold, Self.goldShade, dx: 3)
            for x in [27, 59] as [CGFloat] { c.oval(x, 32, 12, 11.5, fur); c.dot(x, 33, 8, 0xffffff); c.dot(x + (x < 43 ? 1 : -1), 34, 5.2, ink); c.dot(x - 1, 31.5, 1.8, 0xffffff) }
            c.line("M14 22Q26 13 38 21M48 21Q60 13 72 22", 0x2faa62, 5); ball(43, 43, 5.5, 0x2faa62, 0x1d7e45)
            c.dot(43, 21, 5.5, 0xe8f3f7); c.dot(43, 21, 3.6, 0x9cc6da)
            c.line("M43 12V4", Self.goldShade, 3); ball(43, 5, 5, 0xff9bbd, 0xdb5f8c); ball(12, 17, 6, fur, furShade); ball(74, 17, 6, fur, furShade)

        case .dragonBoat:
            let hull: UInt32 = 0xe04a35, hullShade: UInt32 = 0xab2d1e, green: UInt32 = 0x2fae70, greenShade: UInt32 = 0x1e7f4e
            for (i, x) in [36, 49, 62, 75].enumerated() as EnumeratedSequence<[CGFloat]> {
                c.line("M\(x + 3) 54L\(x - 7) 80", 0xb98050, 3); c.about(x - 7, 79, turn: 20).oval(x - 7, 79, 3, 5.5, 0xb98050)
                solid("M\(x - 5) 64L\(x - 3) 48Q\(x) 45 \(x + 4) 48L\(x + 7) 64Z", i % 2 == 0 ? Self.gold : 0x3b8fe0, i % 2 == 0 ? Self.goldShade : 0x2468ae, dx: 2)
                ball(x, 41, 4.8, 0xf6cfa6, 0xd9a878); c.shape("M\(x - 5) 40Q\(x) 32 \(x + 5) 40Z", Self.red)
            }
            solid("M16 62Q48 72 82 62L92 50Q95 64 82 76Q48 84 22 76Z", hull, hullShade, dx: 3, dy: 3)
            c.line("M24 68Q48 75 80 68M88 58L82 68", Self.gold, 2.6)
            solid("M18 74Q8 60 14 48L10 46Q0 46 2 38Q8 30 18 32Q30 34 28 48Q28 58 34 66Q28 78 18 74Z", green, greenShade, dx: 4)
            c.line("M20 66Q15 56 20 46M26 68Q21 58 24 50", 0x8fe0b0, 2); c.shape("M3 41L12 43L10 46L4 46Z", 0x9c1d17); c.line("M4 41L5.5 43L7 41.500L8.5 43.5", 0xffffff, 1.2)
            c.dot(14, 37, 2.8, 0xffffff); c.dot(13.5, 37.2, 1.5, ink); c.line("M18 32Q18 22 10 20M23 34Q28 24 22 18", Self.gold, 3); c.line("M4 38Q-1 34 2 30", Self.gold, 1.6)
            c.shape("M24 34Q36 36 32 50L28 46L31 58L26 54Z", 0xff8b3d)
            c.shape("M0 80Q8 74 16 79Q24 74 32 79Q40 74 48 79Q56 74 64 79Q72 74 80 79Q88 74 96 80V88H0Z", 0x5fb6d6); c.line("M10 84H24M44 85H60M74 84H86", 0xc6ebfa, 2)

        case .shadowPuppet:
            c.box(4, 6, 88, 78, 3, 0x7a4a2a); c.box(4, 6, 88, 74, 3, 0x9c643a); c.box(10, 12, 76, 62, 2, 0xffe9b0); c.oval(48, 43, 32, 27, 0xfff6d8)
            c.line("M30 74L36 54M68 74L60 50", 0x5a3a22, 1.7)
            // A general, cut in profile with every joint showing.
            solid("M40 40Q50 34 58 40L64 60Q50 68 34 60Z", 0xd6402f, 0xa82a1e, dx: 3); c.line("M40 48H60M38 56H62", 0xffd86b, 2); for x in [43, 49, 55] as [CGFloat] { c.dot(x, 52, 1.5, 0xfff0c0) }
            c.line("M42 62L38 70M54 62L60 70", 0x226b4a, 5); c.line("M35 71H40M58 71H64", ink, 3)
            c.line("M42 42L32 50L36 55", 0x2b7f57, 5); c.dot(32, 50, 1.5, 0xffd86b); c.line("M57 42L67 46L62 51", 0x2b7f57, 5); c.dot(67, 46, 1.5, 0xffd86b)
            c.shape("M42 37Q40 24 48 22Q56 23 55 30L59 33L55 34Q55 39 49 39Z", 0xf3b27c); c.line("M49 29H53", ink, 2); c.line("M53 35.500H56", 0xa82a1e, 1.5)
            solid("M38 26Q38 18 48 18Q56 18 57 24L47 26L44 32Z", 0x2b7f57, 0x1c5b3c, dx: 2); c.line("M41 20Q32 12 24 20M44 18Q40 8 30 10", 0xd6402f, 2.2); c.dot(48, 17, 2.6, 0xffd86b)
            c.box(8, 84, 8, 4, 1, 0x7a4a2a); c.box(80, 84, 8, 4, 1, 0x7a4a2a)

        case .kite:
            c.line("M48 50Q40 72 58 88", 0x8b98a1, 1.5)
            // A swallow, the kite most often flown.
            solid("M48 28Q22 2 2 14Q4 34 24 38Q38 40 48 46Q58 40 72 38Q92 34 94 14Q74 2 48 28Z", 0x3b8fe0, 0x2468ae, dx: 5, dy: 4)
            c.line("M10 18Q26 14 38 32M86 18Q70 14 58 32", 0xffffff, 3); c.dot(18, 27, 3.6, Self.gold); c.dot(78, 27, 3.6, Self.gold); c.dot(28, 31, 3, 0xff7aa2); c.dot(68, 31, 3, 0xff7aa2)
            solid("M42 40L28 82L42 72L48 54L54 72L68 82L54 40Z", 0x2c3f5c, 0x1b2a40, dx: 3); c.line("M36 74L44 54M60 74L52 54", Self.gold, 2.4)
            solid("M36 30Q38 12 48 10Q58 12 60 30Q58 50 48 54Q38 50 36 30Z", 0xf0433a, 0xb9261f, dx: 4); c.shape("M40 34Q48 28 56 34Q55 46 48 50Q41 46 40 34Z", 0xfff3d8); c.line("M44 38H52M45 43H51", 0xf0433a, 1.8)
            c.dot(43, 21, 4, 0xffffff); c.dot(53, 21, 4, 0xffffff); c.dot(43.5, 21.5, 2, ink); c.dot(52.5, 21.5, 2, ink); c.shape("M45 26H51L48 31Z", Self.gold)

        case .silk:
            let silk: UInt32 = 0xf07fa8, silkShade: UInt32 = 0xc4527d
            solid("M4 26Q30 12 52 24Q74 34 92 20L90 62Q70 74 50 62Q28 52 8 68Z", silk, silkShade, dx: 5, dy: 5)
            c.line("M22 20Q26 40 24 58M42 20Q48 38 44 58M66 29Q70 48 66 67M82 26Q84 46 80 66", 0xffb6cf, 3)
            for (x, y) in [(33, 36), (56, 46), (75, 44), (14, 44)] as [(CGFloat, CGFloat)] { for t in stride(from: 0.0, to: 360, by: 72) { c.about(x, y, turn: t).oval(x, y - 4, 2.2, 3, 0xfff0d0) }; c.dot(x, y, 1.9, Self.gold) }
            solid("M10 82Q30 66 62 74Q84 72 88 82Q50 94 10 82Z", Self.leaf, Self.leafShade, dx: 3, dy: 3); c.line("M14 82Q44 76 84 81", Self.leafShade, 1.6)
            for (x, y, t) in [(66, 75, -14), (80, 80, 18)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.oval(x + 1, y + 1, 9, 5.8, 0xd8cdb6); b.oval(x, y, 9, 5.5, 0xfffaf0); b.line("M\(x - 4) \(y - 2)Q\(x) \(y) \(x + 4) \(y - 2)", 0xe4dac5, 1.3) }
            for (i, x) in [24, 30, 36, 42, 48].enumerated() as EnumeratedSequence<[CGFloat]> { c.dot(x, 76 - (i % 2 == 0 ? 0 : 2.5), 4.6, i % 2 == 0 ? 0xf6f3e8 : 0xe5e0d0) }; c.dot(21.5, 75, 1.2, ink)

        case .lanterns:
            c.line("M4 10Q48 24 92 8", 0x7a4a2a, 2.6)
            func lantern(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ lit: UInt32, _ shade: UInt32, _ rib: UInt32) {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k)
                b.line("M0 -30V-18", 0x7a4a2a, 2); b.solid("M-20 0Q-20 -16 -8 -17H8Q20 -16 20 0Q20 16 8 17H-8Q-20 16 -20 0Z", lit, shade)
                b.oval(-4, -2, 8, 9, rib); b.line("M-9 -16Q-15 0 -9 16M0 -16V16M9 -16Q15 0 9 16", shade, 1.5); b.box(-9, -20, 18, 4.5, 1.5, Self.goldShade); b.box(-9, 15.5, 18, 4.5, 1.5, Self.goldShade); b.line("M-4 20V31M0 20V35M4 20V31", Self.gold, 2)
            }
            lantern(20, 42, 0.85, 0xffb52e, 0xd9851a, 0xffdf8a); lantern(76, 40, 0.85, 0x3fb37c, 0x27845a, 0x8fe0b4); lantern(48, 50, 1.05, 0xf0433a, 0xb9261f, 0xff8a6a)
            c.line("M48 88V86", Self.gold, 2)

        case .scholar:
            c.oval(48, 85, 44, 4, 0xd8cbb0)
            solid("M4 40L62 30L74 78L14 86Z", 0xfdfaf0, 0xdcd2ba, dx: 4, dy: 2)
            // Brush strokes on the paper.
            c.line("M36 44L41 47M30 55L40 53V72L36 70M28 62L35 60L28 70M52 50L44 58L56 70", ink, 3.4)
            solid("M58 66Q58 58 76 58Q94 58 94 68V78Q94 86 76 86Q58 86 58 78Z", 0x59626b, 0x3b434b, dx: 4, dy: 2); c.oval(76, 68, 14, 5.5, 0x2a3036); c.oval(74, 69, 9, 3, 0x11151a)
            c.about(74, 54, turn: -14).box(66, 48, 16, 7, 1.5, 0x24262b); c.about(74, 54, turn: -14).box(68, 49.5, 8, 2.4, 1, Self.gold)
            c.line("M90 4L58 44", 0xb98050, 5); c.line("M90 4L86 9", Self.red, 5.4); c.line("M59.5 42L56 46.5", 0xe9dcc0, 5.5); c.shape("M58 42L61.5 45.500Q56 54 49 55Q50 48 58 42Z", 0x3a3532)
            c.box(8, 76, 10, 8, 1, Self.red); c.line("M11 78V82M15 78V82", 0xffd8cc, 1.4)

        case .yixingTeapot:
            let clay: UInt32 = 0xa65a3c, clayShade: UInt32 = 0x773a24, shine: UInt32 = 0xcf8661
            c.box(2, 80, 92, 8, 3, 0x7a4a2a); c.box(2, 80, 92, 4.4, 2.2, 0xa9713f)
            c.line("M72 46Q92 42 90 58Q88 70 72 70", clayShade, 8); c.line("M72 45.500Q90.5 42 88.8 57.500Q87 69 72 69", clay, 5)
            solid("M22 62Q10 60 6 42L0 38L8 34Q12 34 14 40Q18 50 28 50Z", clay, clayShade, dx: 2)
            solid("M18 58Q18 38 40 36H56Q78 38 78 58Q76 78 60 80H36Q20 78 18 58Z", clay, clayShade, dx: 9, dy: 3)
            solid("M30 37Q34 26 48 26Q62 26 66 37Q48 42 30 37Z", clay, clayShade, dx: 5); ball(48, 22, 5, clay, clayShade); c.line("M30 37.500Q48 42.5 66 37.5", clayShade, 1.8)
            c.line("M27 50Q25 60 30 69", shine, 3.4); c.line("M46 66Q50 56 62 50M50 60L46 54M56 54L55 48M56 54L64 58", 0xe0a585, 1.9)
            c.line("M6 28Q2 23 6 18Q10 13 6 8", 0xc8d6dc, 3)

        case .taiji:
            let robe: UInt32 = 0xfbfaf6, robeShade: UInt32 = 0xcbd2d8, skin: UInt32 = 0xf6cfa6
            c.oval(48, 86, 42, 3.5, 0xa9cf7a)
            c.dot(48, 40, 34, 0xffe3a6); c.dot(48, 40, 28, 0xffefc9)
            // Single whip: one long low stance, the arms opened wide.
            solid("M42 54H56L78 78L84 86H70L50 66L30 86H16L22 78Z", robe, robeShade, dx: 3)
            solid("M40 30Q48 26 56 30L60 58Q48 64 38 58Z", robe, robeShade, dx: 4)
            c.line("M42 34L22 40L8 34", robeShade, 9); c.line("M42 33.500L22 39.500L9 33.8", robe, 6.6); c.line("M54 34L72 36L86 26", robeShade, 9); c.line("M54 33.500L72 35.500L85 26", robe, 6.6)
            c.dot(6, 32, 3.6, skin); c.line("M87 25L90 19", skin, 4.6); c.line("M39 56Q48 61 59 56", ink, 3.6); c.line("M50 58L54 68", ink, 2.6); c.line("M44 34L48 40L52 34M48 40V54", robeShade, 1.5)
            ball(48, 18, 8.5, skin, 0xd9a878); c.shape("M39.5 17Q39 7 48 7.500Q57 7 56.5 17Q52 12 46 13Q42 14 39.5 17Z", ink); c.dot(48, 7, 3.2, ink); c.dot(45, 18.5, 1.1, ink); c.dot(51, 18.5, 1.1, ink); c.line("M46 22Q48 23.2 50 22", 0xb0704f, 1.2)
            c.box(13, 84, 13, 4, 2, ink); c.box(71, 84, 14, 4, 2, ink)

        case .horseFiddle:
            let wood: UInt32 = 0xb5682f, woodShade: UInt32 = 0x84451a, green: UInt32 = 0x2f8f6b
            c.line("M82 14Q90 44 78 82", 0x6e3d1c, 3); c.line("M80 16Q80 48 76 80", 0xf6efdf, 1.8)
            solid("M22 56H62L70 86H14Z", wood, woodShade, dx: 7, dy: 0); c.shape("M26 60H58L64 82H20Z", green); c.shape("M42 62Q52 66 50 74Q42 82 34 74Q32 66 42 62Z", Self.gold); c.shape("M42 66Q47 68 46 73Q42 77 38 73Q37 68 42 66Z", green)
            c.box(38, 22, 8, 38, 1, woodShade); c.box(38, 22, 5, 38, 1, wood); c.line("M40.5 26V80M44 26V80", 0xfdf8ea, 1.2); c.box(35, 72, 14, 3, 1, 0xf0ddb0)
            c.line("M30 30H54M32 36H52", woodShade, 3); c.dot(29, 30, 2.8, wood); c.dot(55, 30, 2.8, wood)
            solid("M36 26Q34 12 42 4L46 0L48 5Q58 8 62 18Q62 23 57 22L48 18Q50 24 46 26Z", wood, woodShade, dx: 3); c.dot(49, 10, 1.6, ink); c.line("M41 5Q32 12 35 24", 0x4a2a14, 4)

        case .miaoSilver:
            let silver: UInt32 = 0xdfe7ee, silverShade: UInt32 = 0xa3b1be, skin: UInt32 = 0xf6cfa6
            solid("M12 88Q14 68 36 64H60Q82 68 84 88Z", 0x2b3f86, 0x1b2a60, dx: 5); c.line("M16 80L24 76M72 76L80 80", Self.red, 4)
            // The great horned crown.
            c.line("M34 24Q8 20 8 2Q16 12 36 16M62 24Q88 20 88 2Q80 12 60 16", silverShade, 4); c.shape("M36 26Q4 26 6 0Q14 16 38 17Z", silver); c.shape("M60 26Q92 26 90 0Q82 16 58 17Z", silver)
            ball(48, 40, 17, skin, 0xdcaa7c); c.shape("M30 38Q29 20 48 19Q67 20 66 38Q60 30 48 30Q36 30 30 38Z", ink)
            solid("M28 32Q28 14 48 12Q68 14 68 32Q48 24 28 32Z", silver, silverShade, dx: 4); for x in [34, 41, 48, 55, 62] as [CGFloat] { let y: CGFloat = 33 - (1 - abs(x - 48) / 20) * 4; c.line("M\(x) \(y - 2)V\(y + 3)", silverShade, 1.6); c.dot(x, y + 4, 1.7, silver) }
            for x in [36, 48, 60] as [CGFloat] { let y: CGFloat = x == 48 ? 10 : 14; for t in stride(from: 0.0, to: 360, by: 72) { c.about(x, y, turn: t).oval(x, y - 3.6, 2, 3, silver) }; c.dot(x, y, 2, Self.red) }
            c.dot(41, 42, 1.9, ink); c.dot(55, 42, 1.9, ink); c.line("M44 49Q48 52 52 49", 0xc05a50, 2); c.oval(37, 47, 3, 1.8, 0xf7a99a); c.oval(59, 47, 3, 1.8, 0xf7a99a); c.line("M30 46V54M66 46V54", silver, 3)
            c.line("M30 62Q48 84 66 62", silverShade, 7); c.line("M30 61Q48 83 66 61", silver, 4.6); c.line("M26 66Q48 94 70 66", silver, 2.6); for x in [40, 48, 56] as [CGFloat] { c.dot(x, 82 - abs(x - 48) * 0.2, 2, silver) }

        case .thangka:
            c.line("M30 8L48 0L66 8", 0x7a4a2a, 1.8)
            c.box(12, 7, 72, 5, 2.5, 0x8a5a35); solid("M16 11H80V82H16Z", 0x2c5fa8, 0x1d4480, dx: 5, dy: 0); c.box(12, 81, 72, 6, 3, 0x8a5a35); c.dot(12, 84, 4, Self.gold); c.dot(84, 84, 4, Self.gold)
            c.box(24, 18, 48, 56, 1, Self.gold); c.box(26.5, 20.5, 43, 51, 1, 0xb93a2c)
            // A mandala, not a deity.
            c.dot(48, 46, 20, 0x2f8f6b); c.dot(48, 46, 17.5, Self.gold); c.dot(48, 46, 16, 0x2c5fa8)
            c.box(37, 35, 22, 22, 1, 0xfff1cf); c.box(39, 37, 18, 18, 1, 0xe2574a); c.box(45, 31, 6, 5, 1, 0xfff1cf); c.box(45, 56, 6, 5, 1, 0xfff1cf); c.box(33, 43, 5, 6, 1, 0xfff1cf); c.box(58, 43, 5, 6, 1, 0xfff1cf)
            for t in stride(from: 0.0, to: 360, by: 45) { c.about(48, 46, turn: t).oval(48, 41, 2.2, 4, t.truncatingRemainder(dividingBy: 90) == 0 ? 0xffd86b : 0xffffff) }; c.dot(48, 46, 2.6, 0x2c5fa8)
            for (x, y) in [(31, 25), (65, 25), (31, 67), (65, 67)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.8, 0xfff1cf); c.dot(x, y, 1.3, 0x2f8f6b) }

        case .paperCut:
            let paper: UInt32 = 0xe23b30, hole: UInt32 = 0xfff3e2
            c.box(8, 5, 82, 83, 3, 0xd9c8a8); c.box(6, 4, 82, 82, 3, hole)
            c.dot(47, 45, 37, paper); c.dot(47, 45, 32.5, hole); c.dot(47, 45, 30.5, paper)
            for t in stride(from: 0.0, to: 360, by: 30) { c.about(47, 45, turn: t).dot(47, 10.2, 1.5, hole) }
            // A pair of fish among waves, for plenty.
            for t in [0.0, 180] {
                let b = c.about(47, 45, turn: t)
                b.shape("M27 42Q30 22 50 24Q64 28 68 40L74 34Q75 44 66 47Q60 40 50 40Q36 40 27 42Z", hole)
                b.shape("M31 39Q34 26 49 27.500Q59 30 64 41Q56 36.5 48 36.500Q38 36.5 31 39Z", paper); b.dot(37, 34, 1.7, hole); b.line("M43 29Q46 32 44 36M49 29.500Q52 32 50 36M55 32Q57 34 56 37", hole, 1.5)
            }

        default: break
        }
    }
}
