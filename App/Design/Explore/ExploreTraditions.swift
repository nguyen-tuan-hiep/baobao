import SwiftUI

/// Explore's arts, crafts and customs: the second set.
extension ExploreArt {
    func drawTraditions(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let skin: UInt32 = 0xfbd9b8, skinShade: UInt32 = 0xe3b48c, hair: UInt32 = 0x2f2a2e, ink: UInt32 = 0x33302f
        func face(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            ball(x, y, r, skin, skinShade); c.dot(x - r * 0.38, y + 1, 1.8, ink); c.dot(x + r * 0.38, y + 1, 1.8, ink)
            c.oval(x - r * 0.55, y + r * 0.42, 2.8, 1.8, 0xf5a59a); c.oval(x + r * 0.55, y + r * 0.42, 2.8, 1.8, 0xf5a59a); c.line("M\(x - 3) \(y + r * 0.48)Q\(x) \(y + r * 0.7) \(x + 3) \(y + r * 0.48)", 0xc2413a, 1.7)
        }

        switch self {
        case .kunqu:
            solid("M26 88Q24 62 36 54H60Q72 62 70 88Z", 0xf49ab0, 0xcf6d88, dx: 7, dy: 0); c.line("M48 54L38 88M48 54L58 88", 0xffffff, 3); c.shape("M42 54L48 66L54 54Z", 0x7ac4c0)
            solid("M36 58Q20 60 12 76Q8 88 16 88L30 72Z", 0xf7b3c4, 0xcf6d88, dx: 4); c.shape("M8 80Q4 92 18 90L24 80Z", 0xffffff); solid("M60 58Q74 52 78 38L86 42Q86 62 66 72Z", 0xf7b3c4, 0xcf6d88, dx: 4)
            // A painted fan.
            c.shape("M82 40L62 16Q82 2 95 24Z", 0xfff6e2); c.line("M82 40L68 13M82 40L78 9M82 40L88 14", 0xd8b777, 1.6); c.dot(77, 20, 3, Self.red); c.dot(84, 22, 2.2, Self.red); c.line("M72 20Q80 24 88 19", Self.leafShade, 1.6)
            solid("M28 36Q26 14 48 12Q70 14 68 36L64 46H32Z", hair, 0x1c181b); face(48, 36, 15); c.shape("M34 30Q38 20 48 22Q58 20 62 30Q54 25 48 28Q42 25 34 30Z", hair)
            for (x, y, r) in [(34, 20, 4), (41, 14, 4.5), (48, 11, 5.5), (55, 14, 4.5), (62, 20, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0x79d2dd, 0x3d9db0); c.dot(x, y, 1.5, Self.gold) }
            c.line("M31 30V50M65 30V50", 0x79d2dd, 2.4); c.dot(31, 52, 2.6, Self.red); c.dot(65, 52, 2.6, Self.red)

        case .faceChanging:
            solid("M10 88Q12 62 34 58H62Q84 62 86 88Z", 0x27304a, 0x171d30, dx: 8, dy: 0); c.line("M34 60Q48 74 62 60M20 80Q48 92 76 80", Self.gold, 2.6)
            solid("M22 26Q24 4 48 4Q72 4 74 26L78 34H18Z", 0x27304a, 0x171d30, dx: 6); c.line("M20 31H76", Self.gold, 3); ball(48, 12, 5, Self.red, Self.redShade); c.dot(33, 20, 2.6, Self.gold); c.dot(63, 20, 2.6, Self.gold)
            // Half of one mask over half of the next.
            solid("M24 34H72Q74 62 48 70Q22 62 24 34Z", Self.red, Self.redShade, dx: 0, dy: 2); c.shape("M48 34H72Q74 62 48 70Z", 0x2f9e6e)
            c.shape("M27 43Q35 36 45 44Q38 51 29 49Z", 0xffffff); c.shape("M69 43Q61 36 51 44Q58 51 67 49Z", Self.gold); c.dot(37, 45, 2.8, ink); c.dot(59, 45, 2.8, ink)
            c.line("M26 38Q34 32 44 39M70 38Q62 32 52 39", ink, 3); c.line("M48 36V56", Self.gold, 3); c.line("M40 61Q48 66 56 61", 0xffffff, 3); c.shape("M30 54Q36 52 38 58L33 60Z", 0xffffff); c.shape("M66 54Q60 52 58 58L63 60Z", 0xffffff)
            c.line("M82 66L92 44", 0xc58a55, 3); solid("M78 50L84 22Q98 24 96 46Q92 54 86 54Z", 0xf4e4bd, 0xd2b877, dx: 3)

        case .yingge:
            c.line("M36 66L28 86M58 66L70 84", hair, 9); c.line("M24 87H34M66 87H78", 0xffffff, 4)
            solid("M28 44Q48 36 66 44L64 68Q46 74 30 68Z", Self.red, Self.redShade, dx: 5); c.line("M29 62Q46 68 65 62", Self.gold, 4); c.line("M34 44L56 66M60 43L38 66", 0xffffff, 2.4)
            c.line("M30 48L12 36M64 48L82 34", Self.red, 9); c.dot(11, 35, 4.6, skin); c.dot(83, 33, 4.6, skin); c.line("M2 48L22 20M74 14L94 52", 0xf0b63c, 4.6); c.line("M5 44L8 39.500M17 27L20 22.500M77 20L79.500 24.500M88 41L90.500 45.500", Self.red, 4.6)
            face(48, 26, 14); c.shape("M34 26Q34 10 48 10Q62 10 62 26Q58 18 48 20Q38 18 34 26Z", 0x3a57a8); c.shape("M37 25Q42 20 46 26Q42 30 38 29Z", ink); c.shape("M59 25Q54 20 50 26Q54 30 58 29Z", ink); c.dot(42, 26, 1.6, 0xffffff); c.dot(54, 26, 1.6, 0xffffff); c.shape("M41 33Q48 30 55 33L52 44H44Z", hair); c.line("M45 34Q48 36 51 34", Self.red, 1.8)
            ball(48, 8, 5, Self.red, Self.redShade); ball(36, 13, 3.5, Self.gold, Self.goldShade); ball(60, 13, 3.5, Self.gold, Self.goldShade)

        case .batik:
            let indigo: UInt32 = 0x2c4a9c, dark: UInt32 = 0x1d3272, wax: UInt32 = 0xf3f6fb
            c.line("M4 10H92", Self.bark, 5); c.dot(4, 10, 3.6, Self.bark); c.dot(92, 10, 3.6, Self.bark)
            solid("M12 10H84V80Q72 88 60 80Q48 74 36 81Q24 88 12 80Z", indigo, dark, dx: 5, dy: 3); c.line("M17 15H79V75M17 15V75", wax, 1.8)
            ball(48, 44, 19, wax, wax); ball(48, 44, 16, indigo, indigo)
            for k in 0..<8 { let b = c.about(48, 44, turn: Double(k) * 45); b.shape("M48 42Q43 35 48 29Q53 35 48 42Z", wax) }
            c.dot(48, 44, 3, wax)
            for (x, y, t) in [(25, 24, 0), (71, 24, 90), (71, 65, 180), (25, 65, 270)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.line("M\(x - 5) \(y + 6)Q\(x - 7) \(y - 6) \(x + 4) \(y - 5)Q\(x + 8) \(y) \(x + 2) \(y + 3)Q\(x - 2) \(y + 2) \(x) \(y - 1)", wax, 2.2) }

        case .newYearPrint:
            c.box(10, 2, 76, 86, 3, 0xd9b777); c.box(10, 2, 73, 83, 3, 0xfff1d0); c.line("M15 7H78V80H15Z", Self.red, 2.4)
            // The plump child with a carp.
            solid("M28 74Q24 54 40 48H58Q72 54 68 74Q48 82 28 74Z", Self.red, Self.redShade); c.dot(48, 56, 4, Self.gold); face(48, 32, 16); c.oval(48, 17, 9, 5, hair); c.line("M34 22L30 14M62 22L66 14", hair, 5); c.dot(30, 14, 3, Self.red); c.dot(66, 14, 3, Self.red); c.dot(48, 24, 1.8, Self.red)
            solid("M18 66Q30 52 54 58Q64 60 72 54Q80 50 78 60Q80 72 70 68Q58 78 36 77Q22 76 18 66Z", 0xffa02e, 0xd86f14, dx: 3, dy: 3); c.dot(27, 65, 2.4, 0xffffff); c.dot(27, 65, 1.3, ink); for (x, y) in [(38, 64), (46, 63), (54, 65), (42, 70), (50, 70)] as [(CGFloat, CGFloat)] { c.line("M\(x - 3) \(y - 3)Q\(x + 2) \(y) \(x - 3) \(y + 3)", 0xffd68c, 1.8) }
            c.line("M32 58Q38 66 46 62M64 56Q62 64 56 64", skin, 6)

        case .suEmbroidery:
            c.line("M36 74L22 88M60 74L74 88M48 74V84", Self.bark, 5); ball(48, 42, 39, 0xc58a55, 0x8f5a2f); ball(48, 42, 33, 0xfdf7ec, 0xeee3cc)
            c.line("M20 58Q40 52 50 38Q58 26 76 24", Self.bark, 3); c.line("M50 38Q46 28 38 24", Self.bark, 2.4)
            for (x, y, r) in [(36, 23, 6), (62, 28, 7), (32, 55, 5.5), (74, 26, 4.5)] as [(CGFloat, CGFloat, CGFloat)] { Flat.blossom(c, x, y, r, 0xf27fa0) }
            solid("M42 52Q46 42 58 44Q66 46 64 54Q58 64 46 62Q34 66 26 70Q32 58 42 52Z", 0x4ba3dc, 0x2a72a8, dx: 3, dy: 3); c.shape("M44 60Q54 64 62 56Q58 64 48 63Z", 0xffb257); c.dot(59, 49, 1.7, ink); c.shape("M64 49L71 50L64 53Z", 0xf39c2f)
            c.line("M78 88L92 56", 0xc9d3d9, 2.4); c.line("M91 58Q84 44 74 52Q66 58 64 54", 0x2a72a8, 1.6)

        case .cloisonne:
            let enamel: UInt32 = 0x1f6fc4, enamelShade: UInt32 = 0x134a8c
            c.box(30, 82, 36, 6, 2, Self.goldShade); c.box(30, 82, 36, 3.5, 2, Self.gold)
            solid("M38 10H58V26Q58 32 68 38Q80 48 76 62Q70 78 60 83H36Q26 78 20 62Q16 48 28 38Q38 32 38 26Z", enamel, enamelShade, dx: 9, dy: 1); c.box(34, 5, 28, 6, 2.5, Self.goldShade); c.box(34, 5, 28, 3.6, 2, Self.gold); c.line("M38.500 28H57.500M26 40Q48 48 70 40M26 74Q48 82 70 74", Self.gold, 2.2)
            Flat.blossom(c, 48, 59, 12, Self.red, heart: Self.gold); Flat.blossom(c, 27, 57, 5.5, 0xffffff, heart: Self.gold); Flat.blossom(c, 69, 57, 5.5, 0xffd24d, heart: Self.red)
            c.line("M36 66Q30 70 32 74M60 66Q66 70 64 74M35 51Q30 46 34 44M61 51Q66 46 62 44", 0x54c59d, 2.6); c.line("M43 14V23M48 13V24M53 14V23", 0x5fc9e8, 2); c.line("M38 20Q26 18 28 30Q30 36 36 34M58 20Q70 18 68 30Q66 36 60 34", Self.gold, 3.4)

        case .celadon:
            let glaze: UInt32 = 0x9ccdb0, glazeShade: UInt32 = 0x6ba486, light: UInt32 = 0xd2ecdc
            solid("M26 8H46V24Q46 32 56 40Q64 52 58 70Q52 86 46 88H26Q20 86 14 70Q8 52 16 40Q26 32 26 24Z", glaze, glazeShade, dx: 8, dy: 1); c.oval(36, 8, 14, 4, glazeShade); c.oval(36, 7, 14, 4, light); c.oval(36, 7.500, 10, 2.4, glazeShade)
            for x in [20, 28, 36, 44, 52] as [CGFloat] { c.line("M\(36 + (x - 36) * 0.5) 46Q\(x) 62 \(36 + (x - 36) * 0.6) 82", glazeShade, 1.8) }
            c.line("M20 50Q18 58 20 66", light, 3); c.line("M27 26H45", light, 2)
            solid("M56 68H94Q92 82 82 88H68Q58 82 56 68Z", glaze, glazeShade, dx: 6, dy: 0); c.oval(75, 68, 19, 5, glazeShade); c.oval(75, 67, 19, 5, light); c.oval(75, 67.500, 15, 3.5, glaze)

        case .sancai:
            let amber: UInt32 = 0xc9792b, amberShade: UInt32 = 0x965014, cream: UInt32 = 0xf6e7c0, green: UInt32 = 0x4f9a52
            c.box(10, 82, 76, 6, 2, 0x3c7a40); c.box(10, 82, 76, 3.5, 2, green)
            c.line("M26 60V82M36 62V82M62 62V82M72 60V82", amberShade, 7); c.line("M25 60V82M61 62V82", amber, 6)
            c.line("M78 46Q90 50 86 66", 0x3c7a40, 6); solid("M20 48Q30 40 48 44Q66 40 78 46Q82 60 74 66Q48 72 24 66Q16 58 20 48Z", amber, amberShade, dx: 5, dy: 4)
            solid("M20 56Q20 38 24 26Q14 32 8 28Q8 20 18 16Q26 8 34 12Q44 20 42 50Q32 60 20 56Z", amber, amberShade, dx: 5); c.shape("M26 9L30 2L33 11Z", amber); c.line("M35 14Q46 24 44 44", cream, 5); c.dot(20, 20, 2, ink)
            c.shape("M40 42Q54 34 66 42L68 58Q54 66 40 58Z", green); c.shape("M44 40Q54 30 64 40Q54 46 44 40Z", cream); c.line("M44 58V66M52 61V71M60 60V68", green, 4); c.line("M48 58V64M56 60V67", cream, 3.4); c.line("M22 48Q30 54 40 50", 0x3c7a40, 3)

        case .waterFestival:
            c.oval(48, 85, 40, 4, 0x8fd4f0)
            for (x, coat, coatShade, s) in [(26, 0xff8ab0, 0xd65c86, 1), (70, 0x57b98a, 0x37906a, -1)] as [(CGFloat, UInt32, UInt32, CGFloat)] {
                solid("M\(x - 12) 86L\(x - 9) 56H\(x + 9)L\(x + 12) 86Z", coat, coatShade, dx: 4, dy: 0); c.line("M\(x - 11) 78H\(x + 11)", Self.gold, 2.4); solid("M\(x - 10) 46Q\(x) 40 \(x + 10) 46V60H\(x - 10)Z", 0xffffff, 0xdde3e6, dx: 4, dy: 0)
                c.line("M\(x + 8 * s) 48L\(x + 18 * s) 38", skin, 5); face(x, 32, 11); c.shape("M\(x - 12) 31Q\(x - 10) 18 \(x) 18Q\(x + 10) 18 \(x + 12) 31Q\(x + 4) 23 \(x - 12) 31Z", hair); ball(x - 5 * s, 17, 5.5, hair, 0x1c181b); Flat.blossom(c, x + 4 * s, 19, 4.5, Self.red)
                solid("M\(x + 12 * s) 40L\(x + 14 * s) 30H\(x + 24 * s)L\(x + 23 * s) 41Z", 0xd8dfe3, 0xaab6bd, dx: 2 * s, dy: 0)
            }
            c.line("M43 30Q42 14 33 9M53 30Q54 14 63 9", 0x4bb6e8, 4); c.line("M46 30Q46 12 41 4M50 30Q50 12 55 4", 0x7fd0f5, 3.4); for (x, y, r) in [(30, 13, 2.4), (48, 3, 2.6), (66, 13, 2.4), (37, 3, 1.8), (59, 3, 1.8), (48, 14, 2)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0x7fd0f5) }

        case .muqam:
            // A long-necked dutar and a frame drum.
            let t = c.about(38, 52, turn: 20)
            t.line("M38 0V52", 0x7a4426, 6); t.line("M37 0V52", 0xb77a45, 3.4); for y in [14, 22, 30, 38] as [CGFloat] { t.line("M34.500 \(y)H41.500", 0xf3e2bd, 1.8) }
            t.solid("M38 42Q50 52 53 68Q53 88 38 88Q23 88 23 68Q26 52 38 42Z", 0xe2a558, 0xab6d28, dx: 6, dy: 2); t.line("M31 82L38 48L45 82M28 72Q38 80 48 72", 0x7a4426, 1.8); t.line("M36.500 2V80M39.500 2V80", 0xfdf6e8, 1); t.box(31, 77, 14, 3, 1, 0x7a4426); t.dot(33, 4, 2.4, 0x7a4426); t.dot(43, 7, 2.4, 0x7a4426)
            ball(70, 66, 22, 0xb5532e, 0x7f3216); ball(70, 66, 17.5, 0xfbf0d8, 0xe0cda4); c.line("M58 66Q64 56 70 66Q76 76 82 66", Self.red, 2.4); c.dot(70, 66, 3, Self.goldShade)
            for k in 0..<8 { let a = Double(k) * .pi / 4 + 0.2; c.dot(70 + 20 * cos(a), 66 + 20 * sin(a), 1.8, Self.gold) }
            for (x, y) in [(66, 20), (84, 30)] as [(CGFloat, CGFloat)] { c.line("M\(x + 3) \(y)V\(y - 13)L\(x + 9) \(y - 10)", 0x3a57a8, 2.4); c.oval(x, y, 4, 3, 0x3a57a8) }

        case .acrobatics:
            // Plates spin on canes over one who stands on one hand.
            c.box(30, 78, 36, 10, 3, Self.redShade); c.box(30, 78, 36, 6, 3, Self.red); c.line("M34 81H62", Self.gold, 2)
            c.line("M48 78V62", skin, 6); c.line("M48 58Q36 60 28 50", 0x3aa6c9, 6); c.dot(26, 48, 3.6, skin); face(48, 66, 8.5); c.shape("M40 69Q48 78 56 69Q52 78 48 78Q44 78 40 69Z", hair)
            solid("M40 58L42 36H56L57 58Q48 62 40 58Z", 0x3aa6c9, 0x1f7b9b, dx: 4); c.line("M44 38Q38 22 22 20M54 38Q62 24 78 22", 0x3aa6c9, 8); c.line("M41.500 48H56.500", Self.gold, 2.6); c.dot(20, 20, 4, Self.red); c.dot(80, 22, 4, Self.red)
            for (x, y, x2, y2) in [(14, 6, 20, 20), (84, 8, 80, 22), (12, 34, 25, 48)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.line("M\(x2) \(y2)L\(x) \(y)", 0xb07a45, 2.2); c.oval(x, y + 1.5, 13, 3.6, 0xc9d3d9); c.oval(x, y, 13, 3.6, 0xffffff); c.line("M\(x - 8) \(y)H\(x + 8)", 0x2f62b5, 1.8) }
            c.line("M57 54Q68 56 74 48", 0x3aa6c9, 6); c.dot(76, 46, 3.6, skin)

        case .mazu:
            c.shape("M0 82Q8 74 16 82Q24 74 32 82Q40 74 48 82Q56 74 64 82Q72 74 80 82Q88 74 96 82V88H0Z", 0x4bb6e8); c.line("M4 86H20M36 86H56M72 86H90", 0xc6ebfa, 1.8)
            c.oval(48, 32, 27, 27, 0xffe7a3); solid("M20 82Q22 52 34 46H62Q74 52 76 82Q48 88 20 82Z", 0xe8573f, 0xb23a27, dx: 7, dy: 0); c.shape("M40 46L48 82L56 46Z", Self.gold); c.line("M24 74Q48 80 72 74", Self.gold, 3); solid("M34 54Q24 64 34 70H62Q72 64 62 54L54 62H42Z", 0xf0715b, 0xb23a27, dx: 4); c.box(44, 48, 8, 18, 2, 0xfdf6e8)
            face(48, 32, 13); c.shape("M34 30Q36 18 48 18Q60 18 62 30Q56 24 48 24Q40 24 34 30Z", hair); solid("M32 20L36 8L42 13L48 4L54 13L60 8L64 20Q48 14 32 20Z", Self.gold, Self.goldShade, dx: 4); for x in [38, 43, 48, 53, 58] as [CGFloat] { c.line("M\(x) 17V24", Self.gold, 1.2); c.dot(x, 24, 1.4, Self.red) }

        case .peony:
            c.line("M48 88Q46 70 48 58M48 80Q34 78 26 66M48 76Q62 74 72 62", Self.leafShade, 4)
            solid("M28 72Q8 74 2 58Q20 50 28 72Z", Self.leaf, Self.leafShade, dx: 3); solid("M68 70Q88 74 94 56Q76 48 68 70Z", Self.leaf, Self.leafShade, dx: 3); solid("M44 84Q26 92 16 82Q30 72 44 84Z", Self.leaf, Self.leafShade, dx: 3)
            for (k, r, d, a, b) in [(8, 15, 23, 0xf06a94, 0xc93f6d), (7, 13, 14, 0xf78fb0, 0xd95782), (5, 9, 6.5, 0xffb7cd, 0xec7fa2)] as [(Int, CGFloat, CGFloat, UInt32, UInt32)] {
                for i in 0..<k { let t = Double(i) / Double(k) * 2 * .pi + Double(k); ball(48 + d * cos(t), 38 + d * 0.92 * sin(t), r, a, b) }
            }
            for i in 0..<7 { let t = Double(i) * 0.9; c.dot(48 + 4 * cos(t), 37 + 4 * sin(t), 1.9, Self.gold) }

        case .umbrella:
            c.line("M49 30L60 84", Self.bark, 4.4); c.line("M59.500 82L61 88", Self.gold, 4.4); c.line("M50 40L30 44M51 42L74 38", 0xc58a55, 2)
            solid("M46 4Q84 6 94 40Q84 34 74 42Q64 36 53 45Q42 39 31 48Q20 44 6 54Q4 18 46 4Z", 0xe8483a, 0xb02a22, dx: 6, dy: 3)
            c.line("M46 5Q34 22 31 47M46 5Q50 24 53 44M46 5Q66 18 74 41", 0xb02a22, 1.8); c.shape("M46 4Q58 5 66 9Q54 16 32 13Q38 7 46 4Z", 0xf6c445); c.dot(46, 3.5, 3.4, Self.bark)
            Flat.blossom(c, 41, 31, 6.5, 0xffffff); Flat.blossom(c, 64, 27, 6.5, 0xffffff); Flat.blossom(c, 22, 35, 5, 0xffffff); c.line("M46 34Q52 38 56 34", 0xf6c445, 1.8)

        case .fireworks:
            c.oval(48, 85, 36, 4, 0x9db3bf)
            for (x, h, a, b) in [(32, 26, Self.red, Self.redShade), (48, 32, 0x3f7fd0, 0x29589a), (64, 26, Self.gold, Self.goldShade)] as [(CGFloat, CGFloat, UInt32, UInt32)] { c.box(x - 7, 86 - h, 14, h, 2, b); c.box(x - 7, 86 - h, 10.5, h, 2, a); c.line("M\(x - 7) \(92 - h)H\(x + 7)M\(x - 7) 80H\(x + 7)", 0xfff1d0, 2.2) }
            for (x, y, r, a) in [(26, 26, 20, 0xff5a4f), (70, 22, 20, 0xffb21f), (48, 36, 13, 0x2ea8ea)] as [(CGFloat, CGFloat, CGFloat, UInt32)] {
                for k in 0..<12 { let t = Double(k) * .pi / 6, p = CGPoint(x: x + r * cos(t), y: y + r * sin(t)); c.line("M\(x + r * 0.35 * cos(t)) \(y + r * 0.35 * sin(t))L\(p.x) \(p.y)", a, 2.8); c.dot(p.x, p.y, 2.3, a) }
                c.dot(x, y, 3, a)
            }
        default: break
        }
    }
}
