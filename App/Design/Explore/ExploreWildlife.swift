import SwiftUI

/// Explore's animals: the third set.
extension ExploreArt {
    func drawWildlife(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let ink: UInt32 = 0x33302f, grass: UInt32 = 0x9ccb5d, grassShade: UInt32 = 0x78a843, water: UInt32 = 0x5fb6d6, waterShade: UInt32 = 0x3b93b8, foam: UInt32 = 0xc6ebfa

        switch self {
        case .yak:
            let coat: UInt32 = 0x59463c, coatShade: UInt32 = 0x3d2f28, pale: UInt32 = 0xcdbfae
            solid("M0 88Q24 79 48 83Q74 79 96 88Z", 0xc9c26e, 0xa49d4c, dx: 3, dy: 2)
            for x in [36, 46, 70, 79] as [CGFloat] { c.box(x - 3, 70, 7, 16, 2, coatShade) }
            c.line("M88 46Q96 56 91 68", coatShade, 6); ball(90, 70, 5, coat, coatShade)
            solid("M22 46Q30 26 44 28Q62 32 80 32Q92 38 91 58L89 78L84 72L80 80L74 73L69 81L63 74L57 81L51 74L45 81L39 74L33 80L28 70Q20 58 22 46Z", coat, coatShade, dx: 5, dy: 3)
            c.line("M40 56V70M50 58V72M60 57V72M70 58V72M79 56V70", 0x75604f, 2)
            solid("M56 28H76L79 46H53Z", Self.red, Self.redShade, dx: 3); c.line("M55 41H78M57 32H76", Self.gold, 2.2)
            solid("M6 44Q8 32 22 32Q36 34 36 48Q34 66 22 68Q8 66 6 44Z", coat, coatShade, dx: 4); solid("M10 56Q20 50 31 56Q32 68 20 69Q10 68 10 56Z", pale, 0xa89783, dx: 3); c.dot(16.5, 61, 1.7, ink); c.dot(24.5, 61, 1.7, ink); c.dot(13, 48, 2.2, 0xfff6e4); c.dot(28, 48, 2.2, 0xfff6e4); c.dot(13, 48.3, 1.3, 0x120d0a); c.dot(28, 48.3, 1.3, 0x120d0a)
            c.line("M10 36Q-4 32 3 16M32 36Q46 30 39 14", 0xd9cdbb, 4.6); c.shape("M13 34Q20 26 30 34Q28 44 21 46Q14 44 13 34Z", 0x75604f)

        case .snowLeopard:
            let coat: UInt32 = 0xe9e6df, coatShade: UInt32 = 0xbcb8b0, spot: UInt32 = 0x6d6a68
            solid("M0 88L10 74L34 70L62 74L86 70L96 88Z", 0x9aa7b3, 0x74828f, dx: 5, dy: 2); c.shape("M10 74L34 70L62 74L52 79L40 75L26 80Z", 0xffffff)
            c.line("M70 72Q92 76 90 56Q88 42 78 46", coatShade, 11); c.line("M69.5 71.500Q90 75 88.5 56Q87 43.5 78 46.5", coat, 8); c.line("M78 70L80 76M86 64L92 66M86 54L91 51", spot, 3)
            solid("M22 76Q20 52 38 46H58Q76 52 74 76Q72 82 48 82Q24 82 22 76Z", coat, coatShade, dx: 7); solid("M38 56Q48 50 58 56Q61 72 48 80Q35 72 38 56Z", 0xffffff, 0xdcd9d2, dx: 3)
            for (x, y) in [(29, 60), (31, 70), (66, 58), (68, 68), (62, 66)] as [(CGFloat, CGFloat)] { c.dot(x, y, 3.2, spot); c.dot(x, y, 1.4, coatShade) }
            ball(27, 16, 6.5, coat, coatShade); ball(69, 16, 6.5, coat, coatShade); c.dot(27, 17, 3.2, spot); c.dot(69, 17, 3.2, spot)
            solid("M19 34Q18 11 48 10Q78 11 77 34Q75 53 48 55Q21 53 19 34Z", coat, coatShade, dx: 7); c.oval(39, 43, 10, 8, 0xffffff); c.oval(57, 43, 10, 8, 0xffffff); c.oval(48, 49, 8, 4.5, 0xffffff)
            for (x, y, r) in [(40, 16, 2), (48, 14, 2), (56, 16, 2), (43, 21, 1.7), (53, 21, 1.7), (26, 36, 2), (70, 36, 2), (28, 43, 1.8), (68, 43, 1.8), (33, 20, 1.9), (63, 20, 1.9)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, spot) }
            c.oval(37, 32, 4.4, 4, 0xa9cbbf); c.oval(59, 32, 4.4, 4, 0xa9cbbf); c.dot(37, 32, 2.5, ink); c.dot(59, 32, 2.5, ink); c.dot(38, 31, 0.9, 0xffffff); c.dot(60, 31, 0.9, 0xffffff)
            c.shape("M44 38H52Q51 43 48 43.500Q45 43 44 38Z", 0xd98a8a); c.line("M48 43V46M42 47Q45.5 49.5 48 46Q50.5 49.5 54 47", ink, 1.6); c.oval(36, 79, 8, 4.2, coat); c.oval(60, 79, 8, 4.2, coat)

        case .alligator:
            let hide: UInt32 = 0x7f8f5a, hideShade: UInt32 = 0x5a693b, belly: UInt32 = 0xe8dfae
            solid("M0 76Q48 66 96 76V88H0Z", water, waterShade, dx: 0, dy: 4); c.line("M6 84H22M42 85H58M76 84H90", foam, 2)
            solid("M56 50Q82 46 90 30Q93 22 87 18Q98 22 96 38Q92 66 66 74H40V52Z", hide, hideShade, dx: 3, dy: 4); c.line("M90 24L95 22M91 32L97 31M87 41L93 44M80 48L84 53", hideShade, 3)
            solid("M26 50Q46 40 66 48Q76 56 72 70Q50 80 28 72Z", hide, hideShade, dx: 4, dy: 5); for x in [38, 48, 58] as [CGFloat] { c.shape("M\(x - 4) 47L\(x) 40L\(x + 4) 47Z", hideShade) }
            c.shape("M30 68Q50 74 68 68Q62 77 48 77Q36 77 30 68Z", belly)
            solid("M2 60Q2 54 12 54L22 50Q24 42 31 42Q38 43 38 50Q46 56 44 66Q36 74 20 71Q4 70 2 60Z", hide, hideShade, dx: 3, dy: 3); c.shape("M3 63Q18 67 40 63Q38 72 20 71Q6 70 3 63Z", belly); c.line("M3 62.500Q20 67 40 61", hideShade, 1.7)
            for x in [9, 16, 23, 30] as [CGFloat] { c.shape("M\(x - 1.7) 64.500H\(x + 1.7)L\(x) 68Z", 0xffffff) }; c.dot(30, 47.5, 3.6, 0xffe27a); c.box(29.3, 44.8, 1.5, 5.4, 0.7, ink); c.dot(6, 57.5, 1.2, ink)
            c.line("M34 72L30 80M62 70L66 80", hideShade, 7); c.line("M27 81H33M63 81H70", hideShade, 4)

        case .porpoise:
            let skin: UInt32 = 0x7f8f9f, skinShade: UInt32 = 0x5d6c7b
            solid("M0 70Q12 62 24 69Q36 62 48 69Q60 62 72 69Q84 62 96 70V88H0Z", waterShade, 0x2c789a, dx: 0, dy: 4)
            // No fin on its back, and a mouth that seems to smile.
            solid("M10 46Q10 22 36 18Q64 16 78 44Q82 54 82 62L94 72Q84 78 76 72L66 82Q62 74 68 64Q58 72 40 68Q12 66 10 46Z", skin, skinShade, dx: 6, dy: 5)
            c.line("M13 48Q20 56 32 51", 0xe9eef2, 3); c.line("M13 47.500Q20 55 32 50", 0x3f4b57, 2); c.dot(30, 41, 3.2, ink); c.dot(31.2, 40, 1, 0xffffff); c.oval(24, 47, 3.2, 1.8, 0xe59a9a)
            solid("M40 58Q52 62 54 78Q42 76 36 62Z", skinShade, 0x46535f, dx: 2); c.line("M28 24Q40 20 52 26", 0xaab7c3, 3)
            solid("M0 80Q12 72 24 79Q36 72 48 79Q60 72 72 79Q84 72 96 80V88H0Z", water, waterShade, dx: 0, dy: 3); c.line("M12 84H26M56 85H70", foam, 2)
            for (x, y, r) in [(6, 60, 3), (14, 68, 2), (90, 58, 3), (86, 50, 2)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0x9bdcf3) }

        case .ibis:
            let plume: UInt32 = 0xfdf3ee, plumeShade: UInt32 = 0xe3c6be, pink: UInt32 = 0xf7a58f, face: UInt32 = 0xe2402f
            solid("M6 88Q28 80 50 84Q74 80 90 88Z", grass, grassShade, dx: 3, dy: 2)
            c.line("M50 64L48 85M60 64L62 85M48 85H41M62 85H55", 0xc9513c, 3); c.line("M14 86V70M20 86V64M82 86V68", Self.leafShade, 2)
            solid("M40 42Q36 30 28 26L36 16Q48 22 52 38Q76 40 90 62Q92 68 84 67Q62 72 50 66Q38 60 40 42Z", plume, plumeShade, dx: 5, dy: 3)
            c.shape("M58 46Q78 48 90 62Q92 68 84 67Q70 66 60 60Q54 54 58 46Z", pink); c.line("M62 50Q74 54 84 62M60 56Q70 61 80 64", 0xffd8cb, 2)
            c.shape("M36 14Q48 12 56 24Q50 22 49 26Q46 23 44 28Q38 24 36 14Z", plumeShade); ball(32, 19, 8.5, plume, plumeShade); c.shape("M22 20Q22 11 31 11Q36 14 34 21Q31 28 25 26Z", face); c.dot(29, 18, 1.9, 0xffd24d); c.dot(29, 18, 1, ink)
            c.line("M24 22Q8 26 6 46", ink, 4.2); c.line("M6.2 43L6 47", face, 4.2)

        case .peacock:
            let blue: UInt32 = 0x1f8f7a, blueShade: UInt32 = 0x12685a
            c.oval(48, 86, 34, 3.5, grass)
            for (r, n, k) in [(42, 11, 1), (30, 9, 0.85)] as [(CGFloat, Int, CGFloat)] {
                for i in 0..<n { let t = -100 + 200 * Double(i) / Double(n - 1), b = c.about(48, 58, turn: t); b.shape("M48 60L\(48 - 8 * k) \(58 - r)Q48 \(46 - r) \(48 + 8 * k) \(58 - r)Z", r > 40 ? 0x3f9f58 : 0x57b765); b.oval(48, 57 - r, 5 * k, 6 * k, 0xd8a53a); b.oval(48, 58 - r, 3.6 * k, 4.4 * k, 0x2fb5b0); b.dot(48, 59 - r, 2.1 * k, 0x213a8f) }
            }
            c.line("M44 76V86M52 76V86", 0x8a7a5a, 2.4); solid("M34 66Q34 54 42 50L43 32Q48 26 53 32L54 50Q62 54 62 66Q60 80 48 80Q36 80 34 66Z", blue, blueShade, dx: 5, dy: 2)
            c.line("M41 60Q44 63 47 60M49 60Q52 63 55 60M41 67Q44 70 47 67M49 67Q52 70 55 67M45 53Q48 56 51 53", 0x7fd6a8, 1.7)
            ball(48, 28, 7.5, blue, blueShade); c.line("M48 21V11M45 21L42 13M51 21L54 13", blueShade, 1.5); c.dot(48, 10, 2, 0x57b765); c.dot(41.5, 12, 1.8, 0x57b765); c.dot(54.5, 12, 1.8, 0x57b765)
            c.oval(44.5, 28, 2.6, 3, 0xffffff); c.oval(51.5, 28, 2.6, 3, 0xffffff); c.dot(44.7, 28.2, 1.4, ink); c.dot(51.3, 28.2, 1.4, ink); c.shape("M45.8 31H50.200L48 35.500Z", 0xf0b93a)

        case .milu:
            let coat: UInt32 = 0xb98a58, coatShade: UInt32 = 0x8d6337, horn: UInt32 = 0x7a5a3c
            solid("M0 88Q26 80 50 84Q74 80 96 88Z", grass, grassShade, dx: 3, dy: 2); c.oval(78, 85, 14, 2.5, 0x7cc3dc)
            c.line("M46 62V84M76 62L78 84", coatShade, 5); c.line("M40 62L38 85M70 62V85", coat, 5.4); for x in [38, 46, 70, 78] as [CGFloat] { c.box(x - 3.5, 82, 7, 4.5, 1.5, ink) }
            c.line("M83 48Q90 58 86 72", coatShade, 3.4); c.oval(86, 73, 2.8, 5, ink)
            solid("M32 50Q38 42 60 44Q84 42 85 56Q84 70 68 70H46Q32 68 32 50Z", coat, coatShade, dx: 5, dy: 4)
            // Antlers whose tines point back.
            c.line("M26 26Q22 14 28 2M26 18Q36 14 38 4M27 22Q40 24 52 14M40 21Q46 22 52 22", horn, 3.4)
            solid("M32 58Q28 44 24 38L34 30Q42 40 48 48L44 62Z", coat, coatShade, dx: 3); c.line("M32 44Q34 54 40 62", 0x6e4a28, 3)
            solid("M36 30Q32 23 25 25Q14 30 5 40Q4 47 12 46Q26 44 36 30Z", coat, coatShade, dx: 2, dy: 2); c.oval(8, 43, 3.8, 3.6, ink); c.dot(24, 32, 1.9, ink); solid("M34 28L46 24Q45 33 37 33Z", coat, coatShade, dx: 1)

        case .redPanda:
            let coat: UInt32 = 0xd8622d, coatShade: UInt32 = 0xa84218, dark: UInt32 = 0x4a2a20, cream: UInt32 = 0xfff3e2
            c.line("M68 80Q92 84 90 62Q88 48 76 48", coatShade, 14); c.line("M67.5 79.500Q90 83 88.5 62Q87 49.5 76 49.5", coat, 11); c.line("M76 76L75 86M86 70L94 74M84 59L95 57M80 52L82 43", 0xf6c08a, 4.4)
            solid("M24 80Q22 54 38 48H58Q74 54 72 80Q70 88 48 88Q26 88 24 80Z", coat, coatShade, dx: 7); solid("M36 58Q48 50 60 58Q63 78 48 86Q33 78 36 58Z", dark, 0x33190f, dx: 3)
            solid("M20 30Q12 14 18 6Q30 6 38 16Z", cream, 0xdccbb2, dx: 3); solid("M76 30Q84 14 78 6Q66 6 58 16Z", cream, 0xdccbb2, dx: 3); c.shape("M22 24Q18 14 21 10Q29 11 33 17Z", dark); c.shape("M74 24Q78 14 75 10Q67 11 63 17Z", dark)
            solid("M17 36Q17 14 48 13Q79 14 79 36Q76 56 48 57Q20 56 17 36Z", coat, coatShade, dx: 7)
            c.shape("M21 42Q22 32 32 36Q38 44 34 52Q24 50 21 42Z", cream); c.shape("M75 42Q74 32 64 36Q58 44 62 52Q72 50 75 42Z", cream); c.oval(48, 47, 11, 8, cream); c.oval(37, 24, 5, 3.2, cream); c.oval(59, 24, 5, 3.2, cream)
            c.line("M36 36Q32 44 35 52M60 36Q64 44 61 52", coatShade, 3.4); c.dot(37, 34, 3.7, ink); c.dot(59, 34, 3.7, ink); c.dot(38.3, 32.7, 1.2, 0xffffff); c.dot(60.3, 32.7, 1.2, 0xffffff)
            c.oval(48, 42.5, 4, 2.8, ink); c.line("M48 45V48M43 49.500Q46 51.5 48 48.500Q50 51.5 53 49.5", ink, 1.7); c.oval(35, 84, 8, 4.6, dark); c.oval(61, 84, 8, 4.6, dark)

        default: break
        }
    }
}
