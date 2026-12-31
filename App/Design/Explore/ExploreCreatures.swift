import SwiftUI

/// Explore's animals: the fourth set.
extension ExploreArt {
    func drawCreatures(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let ink: UInt32 = 0x33302f, grass: UInt32 = 0x9ccb5d, grassShade: UInt32 = 0x78a843, water: UInt32 = 0x5fb6d6, waterShade: UInt32 = 0x3b93b8, foam: UInt32 = 0xc6ebfa, white: UInt32 = 0xffffff, whiteShade: UInt32 = 0xd3dde4
        func ground(_ lit: UInt32 = 0x9ccb5d, _ shade: UInt32 = 0x78a843) { solid("M0 88Q24 78 48 82Q74 78 96 88Z", lit, shade, dx: 3, dy: 2) }
        func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 2.4) { c.dot(x, y, r, ink); c.dot(x + r * 0.35, y - r * 0.35, r * 0.35, white) }

        switch self {
        case .salamander:
            let hide: UInt32 = 0x8a6f58, hideShade: UInt32 = 0x5f4937
            solid("M0 66Q48 54 96 66V80Q90 88 48 88Q6 88 0 80Z", water, waterShade, dx: 0, dy: 4); c.line("M8 82H22M70 84H88", foam, 2); ball(84, 72, 7, 0xa7b1b6, 0x7c878d); ball(74, 77, 5, 0xa7b1b6, 0x7c878d)
            solid("M56 58Q84 60 90 40Q92 30 84 28Q96 24 96 42Q92 70 64 76Z", hide, hideShade, dx: 3, dy: 3); c.line("M34 68L24 78M58 70L64 80", hideShade, 7); solid("M4 54Q4 38 24 38Q36 38 42 46Q58 46 68 58Q70 72 54 76Q40 78 30 70Q6 72 4 54Z", hide, hideShade, dx: 4, dy: 5)
            c.line("M5 58Q18 68 36 60", hideShade, 2.2); c.dot(13, 47, 1.7, ink); c.dot(29, 46, 1.7, ink); for (x, y, r) in [(21, 43, 2), (42, 54, 3), (52, 60, 3.4), (48, 68, 2.4), (60, 66, 2.6), (34, 52, 2)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, hideShade) }; c.line("M24 78L19 78M24 78L22 82M64 80L68 82M64 80L62 84", hideShade, 2.4)

        case .gibbon:
            c.line("M0 12Q48 4 96 14", Self.bark, 6); for (x, y, t) in [(12, 12, 40), (84, 14, 130), (60, 8, 60)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.solid("M\(x) \(y)Q\(x + 10) \(y - 9) \(x + 22) \(y)Q\(x + 10) \(y + 7) \(x) \(y)Z", Self.leaf, Self.leafShade, dx: 2, dy: 2) }
            func ape(_ x: CGFloat, _ y: CGFloat, _ lit: UInt32, _ shade: UInt32, _ face: UInt32) {
                c.line("M\(x - 7) \(y + 10)Q\(x - 18) \(y - 8) \(x - 12) \(10)M\(x + 7) \(y + 10)Q\(x + 18) \(y - 8) \(x + 12) \(10)", shade, 5.5); c.line("M\(x - 5) \(y + 26)Q\(x - 12) \(y + 34) \(x - 6) \(y + 42)M\(x + 5) \(y + 26)Q\(x + 12) \(y + 34) \(x + 6) \(y + 42)", shade, 5.5)
                c.solid("M\(x - 10) \(y + 12)Q\(x) \(y + 4) \(x + 10) \(y + 12)Q\(x + 12) \(y + 28) \(x) \(y + 31)Q\(x - 12) \(y + 28) \(x - 10) \(y + 12)Z", lit, shade, dx: 4); Flat.ball(c, x, y, 10, lit, shade); c.oval(x, y + 1.5, 7, 6.2, face); eye(x - 3, y, 1.7); eye(x + 3, y, 1.7); c.line("M\(x - 2) \(y + 4.500)Q\(x) \(y + 6) \(x + 2) \(y + 4.500)", ink, 1.3)
            }
            ape(28, 40, 0x4a4c55, 0x303239, 0xc9b6a6); ape(68, 34, 0xf0c06a, 0xc98f36, 0x5d4a40); c.shape("M61 27Q68 19 75 27Q68 30 61 27Z", 0x3b332f)

        case .wildHorse:
            let coat: UInt32 = 0xd9a765, coatShade: UInt32 = 0xaa7a3c, mane: UInt32 = 0x4a352a
            ground(0xd6c77a, 0xb0a054); c.line("M34 60V82M66 60V82", coatShade, 7); c.line("M28 60V84M60 60V84", coat, 7); c.line("M28 76V84M60 76V84M34 76V82M66 76V82", mane, 6.5); c.line("M78 44Q92 50 88 70", mane, 6)
            solid("M20 46Q34 38 50 40Q70 36 80 46Q82 62 70 64Q48 68 28 64Q18 58 20 46Z", coat, coatShade, dx: 5, dy: 4); c.shape("M26 62Q48 68 70 62Q48 60 26 62Z", 0xf6e3bd)
            solid("M22 58Q18 40 22 28Q12 32 4 26Q4 18 14 14Q24 4 34 10Q44 22 42 48Q32 62 22 58Z", coat, coatShade, dx: 5); c.shape("M3 26Q2 18 10 17Q14 22 12 29Q6 29 3 26Z", 0xf6e3bd); c.line("M27 6Q44 12 43 40", mane, 6); c.shape("M22 9L24 1L29 9Z", coatShade); eye(18, 17, 2); c.dot(6, 22, 1.2, ink)

        case .blackCrane:
            ground(0x9ccb5d, 0x78a843); c.oval(66, 85, 26, 3, water); c.line("M44 62L42 86M52 62L56 86", ink, 2.6); c.line("M42 86L36 87M56 86L50 87", ink, 2.2)
            solid("M64 46Q84 50 88 70Q80 66 78 74Q72 66 66 70Q58 64 56 56Z", 0x3d4048, 0x25272d, dx: 3); solid("M24 46Q34 32 56 36Q76 42 74 58Q60 68 42 66Q24 62 24 46Z", 0xeef1f3, 0xc3ccd3, dx: 5, dy: 3); c.line("M42 46Q56 46 66 56M38 54Q50 56 60 62", 0xc3ccd3, 2)
            c.line("M32 48Q20 38 28 26Q34 16 28 10", 0x25272d, 9); c.line("M31.500 47Q20 38 27.500 26Q33 17 28 11", 0x3d4048, 6.5); ball(27, 10, 7, 0x3d4048, 0x25272d); c.shape("M22 6Q27 1 32 6Q28 9 22 9Z", Self.red); c.shape("M21 8L3 13L21 13Z", 0xc9b87c); eye(26, 10, 1.9); c.dot(29.5, 11, 1.4, white)

        case .goldenPheasant:
            ground(); solid("M52 54Q76 46 96 20Q96 44 70 68Q58 72 52 54Z", 0xb5763a, 0x7f4d1f, dx: 3, dy: 3); for (x, y) in [(66, 57), (74, 50), (82, 41), (90, 32), (72, 60), (81, 51)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.6, 0x3b2615) }; c.line("M56 62Q72 60 84 50", Self.red, 3)
            c.line("M36 74V86M44 74V86", Self.goldShade, 2.8); c.line("M36 86L31 87M44 86L39 87", Self.goldShade, 2.2); solid("M22 48Q30 38 46 40Q62 44 62 60Q54 76 38 76Q22 70 22 48Z", 0xe23a2c, 0xad2419, dx: 4, dy: 3)
            solid("M38 44Q54 40 64 54Q60 64 48 62Q38 58 38 44Z", 0x2f62b5, 0x1f4486, dx: 3); c.shape("M36 42Q46 34 58 44Q50 52 38 50Z", 0x2f9e6e)
            solid("M16 34Q18 20 30 22Q46 26 48 40Q40 50 26 48Q16 46 16 34Z", 0xff9f2e, 0xd86f14, dx: 3); c.line("M24 42Q34 44 44 38M22 36Q32 38 42 32M26 30Q34 30 38 28", 0x2b2622, 1.8)
            ball(22, 22, 9, 0xffd24d, 0xe0a21c); solid("M16 16Q26 4 42 16Q40 26 28 26Q22 16 16 16Z", 0xffd24d, 0xe0a21c, dx: 3); c.shape("M14 21L4 25L14 27Z", 0xe8c978); c.oval(18, 25, 4.6, 4, 0xe87a4a); eye(19, 20, 1.9)

        case .takin:
            let coat: UInt32 = 0xf0cb7c, coatShade: UInt32 = 0xc4974a
            ground(); c.line("M32 64V84M68 64V84", coatShade, 9); c.line("M26 64V85M62 64V85", coat, 9); c.line("M22 86H30M58 86H66M32 84H37M68 84H73", ink, 4)
            solid("M16 46Q30 26 50 30Q74 30 84 46Q86 66 72 70Q48 76 26 70Q14 62 16 46Z", coat, coatShade, dx: 6, dy: 4); c.line("M44 66V76M52 67V76M60 66V75", coatShade, 2.4)
            solid("M10 44Q12 26 28 26Q44 28 42 48Q40 66 26 68Q10 64 10 44Z", 0xf7dc9c, coatShade, dx: 4); solid("M15 54Q18 48 26 48Q34 48 36 54Q36 68 26 69Q16 68 15 54Z", 0x6d5648, 0x4b392e, dx: 3); c.dot(22, 60, 1.5, 0x241a15); c.dot(29.5, 60, 1.5, 0x241a15); eye(18, 43, 2.2); eye(34, 43, 2.2)
            c.line("M24 29Q14 24 8 30Q4 24 8 16M28 29Q38 24 46 30Q50 24 46 16", 0x4b423c, 5); c.shape("M18 28Q26 20 35 28Q26 36 18 28Z", 0x4b423c); c.oval(7, 39, 5, 3, coatShade); c.oval(46, 39, 5, 3, coatShade)

        case .barGoose:
            solid("M0 74Q48 64 96 74V88H0Z", water, waterShade, dx: 0, dy: 4); c.line("M8 82H22M44 84H62M76 80H90", foam, 2)
            solid("M22 58Q34 40 58 46Q74 48 92 42Q88 62 74 72Q50 82 32 74Q20 70 22 58Z", 0xcfd5d8, 0x98a3aa, dx: 5, dy: 4); c.line("M42 56Q56 54 72 60M40 64Q54 62 68 68M50 50Q62 50 76 54", 0x7e8a92, 2.4); c.shape("M82 47L94 38L88 56Z", white)
            c.line("M30 62Q20 46 28 30Q32 22 28 16", 0x6e6a68, 10); c.line("M26 56Q19 44 25 30", white, 3.4); ball(27, 16, 9, white, whiteShade); c.line("M22 9Q30 6 35 13M27 19Q33 21 36 18", ink, 3); c.shape("M19 13L6 18Q8 22 19 21Z", 0xf5a02c); eye(24, 15, 1.9)

        case .pallasCat:
            let coat: UInt32 = 0xc9bba6, coatShade: UInt32 = 0x988a76, pale: UInt32 = 0xf4ece0
            solid("M0 88Q10 74 34 76L62 74Q86 74 96 88Z", 0xa7a49c, 0x7f7c74, dx: 4, dy: 2); c.line("M74 74Q94 72 90 54", coatShade, 13); c.line("M73.500 73Q92 71 88.500 54", coat, 9); c.line("M82 74L85 66M88 66L93 62M84 57L93 55", ink, 3)
            solid("M16 78Q12 54 30 48H66Q84 54 80 78Q64 86 48 86Q30 86 16 78Z", coat, coatShade, dx: 6, dy: 3); solid("M34 62Q48 56 62 62Q64 78 48 84Q32 78 34 62Z", pale, 0xd6cab8, dx: 3)
            // Its ears sit low, its brow is flat.
            ball(13, 32, 7, coat, coatShade); ball(83, 32, 7, coat, coatShade); c.dot(13, 32, 3.4, pale); c.dot(83, 32, 3.4, pale)
            solid("M10 38Q8 14 48 12Q88 14 86 38Q84 60 48 60Q12 60 10 38Z", coat, coatShade, dx: 6, dy: 3); c.oval(34, 44, 15, 10, pale); c.oval(62, 44, 15, 10, pale); c.oval(48, 50, 13, 8, pale)
            for (x, y) in [(40, 18), (48, 16), (56, 18), (44, 23), (52, 23), (33, 20), (63, 20)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.6, ink) }; c.line("M20 44L10 47M21 49L13 54M76 44L86 47M75 49L83 54", ink, 2.2)
            for x in [34, 62] as [CGFloat] { c.oval(x, 36, 6, 5, 0xe9cf5c); c.dot(x, 36.500, 2.5, ink) }; c.line("M26 32L41 32M70 32L55 32", ink, 3.6); c.shape("M44.500 43H51.500L48 47Z", 0xd98a8a); c.line("M48 47V50M41 53Q45 49 48 50Q51 49 55 53", ink, 1.7)

        case .reindeer:
            let coat: UInt32 = 0xa58468, coatShade: UInt32 = 0x7a5d45, pale: UInt32 = 0xf1e8dc, horn: UInt32 = 0xc79a62
            solid("M0 88Q24 78 48 82Q74 78 96 88Z", white, 0xcfe0ea, dx: 3, dy: 2); c.line("M40 60V82M72 60V82", coatShade, 6); c.line("M34 60V84M66 60V84", coat, 6); c.line("M31 85H37M63 85H69", ink, 4)
            solid("M28 48Q44 38 62 42Q80 42 80 54Q80 66 66 66Q46 70 32 64Z", coat, coatShade, dx: 5, dy: 4); ball(81, 48, 4.5, white, whiteShade); c.box(48, 41, 18, 14, 3, Self.red); c.line("M48 51H66M52 45H62", Self.gold, 2)
            solid("M26 62Q22 46 26 36Q36 32 44 42Q44 58 36 66Z", pale, 0xcdbfad, dx: 4); solid("M8 40Q8 32 20 28Q34 24 38 34Q38 46 24 47Q10 48 8 40Z", coat, coatShade, dx: 3, dy: 3); c.oval(12, 40, 5, 4.5, pale); c.dot(9, 38.500, 2, ink); eye(24, 35, 2); c.shape("M36 34L47 30L40 40Z", coatShade)
            c.line("M28 28Q18 20 20 4M22 18L10 14M20 10L12 4M32 28Q42 20 50 4M40 18L54 18M46 10L56 8M27 27Q20 26 14 22", horn, 3.6)
            c.line("M28 48Q34 52 42 48", Self.red, 3.4); c.dot(34, 54, 3, Self.gold)

        case .swan:
            solid("M0 72Q48 62 96 72V88H0Z", water, waterShade, dx: 0, dy: 4); solid("M20 60Q34 38 60 44Q78 48 94 34Q94 60 78 70Q52 82 32 74Q18 70 20 60Z", white, 0xc9d8e2, dx: 5, dy: 4)
            c.line("M44 58Q58 50 80 54M42 66Q56 60 74 62", 0xc9d8e2, 2.4); c.line("M28 64Q10 48 24 34Q36 22 26 12", 0xc9d8e2, 10); c.line("M27.500 63Q10 48 23 34Q34 22 25.500 12", white, 7.5); ball(24, 12, 8, white, 0xc9d8e2)
            c.shape("M18 8L4 17Q8 20 19 17Z", 0xffc83d); c.shape("M10 13L2 18Q6 21 13 18.500Z", ink); eye(21, 10, 1.7); c.line("M8 80H22M40 83H60M74 80H90", foam, 2)

        case .tibetanFox:
            let coat: UInt32 = 0xd99a55, coatShade: UInt32 = 0xa96d2c, grey: UInt32 = 0xb3ab9f, greyShade: UInt32 = 0x877f74, pale: UInt32 = 0xfbf3e6
            ground(0xd6c77a, 0xb0a054); solid("M66 78Q92 82 94 58Q90 46 82 52Q82 66 64 68Z", grey, greyShade, dx: 3); c.shape("M94 58Q90 46 82 52Q83 58 82 60Q88 62 94 58Z", white)
            solid("M24 84Q20 60 34 52H62Q76 60 72 84Q48 88 24 84Z", grey, greyShade, dx: 6); solid("M34 58Q48 52 62 58Q64 76 48 84Q32 76 34 58Z", pale, 0xddcfb8, dx: 3); c.line("M40 72V84M56 72V84", coat, 6)
            solid("M22 22L26 4L40 14ZM74 22L70 4L56 14Z", coat, coatShade, dx: 3); c.shape("M27 16L28.500 9L34 14ZM69 16L67.500 9L62 14Z", pale)
            // The square, wide-cheeked face it is known for.
            solid("M12 22Q14 12 30 11H66Q82 12 84 22Q88 44 76 52Q62 58 48 58Q34 58 20 52Q8 44 12 22Z", coat, coatShade, dx: 5, dy: 3); c.shape("M12 30Q22 26 30 38Q36 48 48 48Q60 48 66 38Q74 26 84 30Q86 46 76 52Q62 58 48 58Q34 58 20 52Q10 46 12 30Z", pale)
            for (x, s) in [(32, 1), (64, -1)] as [(CGFloat, CGFloat)] { c.line("M\(x - 6 * s) 32L\(x + 6 * s) 34", ink, 3.8); c.line("M\(x - 7 * s) 28.500L\(x + 6 * s) 31", coatShade, 1.8) }
            c.shape("M42 41H54Q53 47 48 48Q43 47 42 41Z", ink); c.line("M48 48V51M39 53H57", ink, 1.9)

        case .sturgeon:
            let back: UInt32 = 0x6d8796, backShade: UInt32 = 0x4a606d, belly: UInt32 = 0xeef2f1
            solid("M4 60Q48 48 92 60V80Q86 88 48 88Q10 88 4 80Z", water, waterShade, dx: 0, dy: 4); c.line("M12 82H28M66 84H84", foam, 2)
            solid("M70 44Q84 38 92 16Q96 34 88 48Q94 58 92 66Q80 62 70 58Z", back, backShade, dx: 3); solid("M60 38L72 24L74 42Z", back, backShade, dx: 3); solid("M0 58Q12 48 22 42Q44 30 76 44Q80 52 74 58Q50 72 26 66Q12 62 0 58Z", back, backShade, dx: 4, dy: 5)
            c.shape("M2 58Q16 60 30 58Q54 60 76 54Q58 72 28 66Q12 62 2 58Z", belly); solid("M32 62L40 78L48 64Z", back, backShade, dx: 3)
            for x in [28, 37, 46, 55, 64] as [CGFloat] { let y = 40 - (x < 50 ? (x - 28) * 0.14 : 3 - (x - 50) * 0.22); c.shape("M\(x - 4) \(y)L\(x) \(y - 5)L\(x + 4) \(y)L\(x) \(y + 3)Z", 0xdde6e8) }; for x in [32, 42, 52, 62] as [CGFloat] { c.shape("M\(x - 3) 53L\(x) 50L\(x + 3) 53L\(x) 56Z", 0xc2d0d5) }
            eye(20, 50, 2.1); c.line("M9 60V66M13 61V68", backShade, 1.8); c.line("M26 46Q29 53 26 60", backShade, 2); for (x, y, r) in [(8, 40, 2.4), (14, 32, 1.8), (6, 28, 1.4)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0x8fd4f0) }

        case .spottedSeal:
            let coat: UInt32 = 0xc3ccd2, coatShade: UInt32 = 0x929fa8
            solid("M0 78Q48 68 96 78V88H0Z", water, waterShade, dx: 0, dy: 4); solid("M6 74L18 66H80L92 74L84 82H14Z", white, 0xc2dcea, dx: 4, dy: 4)
            solid("M62 62Q80 62 88 48L94 44L92 54L96 60Q86 70 68 74Z", coat, coatShade, dx: 3); solid("M18 74Q14 44 30 30H46Q58 46 74 58Q80 72 66 76H26Q20 76 18 74Z", coat, coatShade, dx: 5, dy: 3); solid("M28 66Q18 70 12 78Q26 80 36 72Z", coat, coatShade, dx: 3); ball(36, 26, 17, coat, coatShade)
            for (x, y, r) in [(40, 48, 2.6), (50, 56, 3), (60, 62, 2.6), (44, 62, 2.4), (54, 68, 2.4), (32, 52, 2.2), (36, 12, 1.7), (44, 15, 1.7), (28, 15, 1.7), (68, 68, 2.4)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0x5f6b74) }
            c.oval(30, 33, 6.500, 5, 0xf1f4f5); c.oval(41, 33, 6.500, 5, 0xf1f4f5); eye(27, 24, 3.3); eye(45, 24, 3.3); c.oval(35.5, 29.5, 3, 2.2, ink); c.line("M35.500 31V34M31 36Q34 38 35.500 34.500Q38 38 40 36", ink, 1.6); c.line("M24 33L14 31M24 36L15 38M47 33L57 31M47 36L56 38", 0x6d7982, 1.3)
        default: break
        }
    }
}
