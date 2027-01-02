import SwiftUI

/// Explore's buildings and food: the last set.
extension ExploreArt {
    func drawFeasts(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let water: UInt32 = 0x4fb3dc, waterShade: UInt32 = 0x2f8fbd, foam: UInt32 = 0xc6ebfa, china: UInt32 = 0xf8f6f0, chinaShade: UInt32 = 0xd6d2c6, far: UInt32 = 0xb3c7d6, farShade: UInt32 = 0x93abbd
        func sea(_ y: CGFloat) { solid("M0 \(y)Q24 \(y - 4) 48 \(y)Q72 \(y + 4) 96 \(y)V88H0Z", water, waterShade, dx: 0, dy: 4) }
        func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat) { solid("M\(x) 86V\(y)H\(x + w)V86Z", far, farShade, dx: 3, dy: 0); var v = y + 6; while v < 82 { c.line("M\(x + 3) \(v)H\(x + w - 5)", 0xdbe8f0, 1.8); v += 7 } }
        func steam(_ xs: CGFloat..., y: CGFloat = 26) { for x in xs { c.line("M\(x) \(y)Q\(x - 4) \(y - 5) \(x) \(y - 10)Q\(x + 4) \(y - 15) \(x) \(y - 20)", 0xc8d6dc, 3) } }
        func plate(_ y: CGFloat = 76) { c.oval(48, y + 3, 46, 11, chinaShade); c.oval(48, y, 46, 11, china); c.oval(48, y, 38, 8, 0xe9e5da) }
        /// A bowl filled to the brim, at y 50.
        func bowl(_ lit: UInt32, _ shade: UInt32, band: UInt32, _ filling: UInt32) {
            solid("M4 50H92Q90 76 68 84H28Q6 76 4 50Z", lit, shade, dx: 11, dy: 0); c.box(31, 82, 34, 6, 2, shade)
            c.line("M10 63Q48 80 86 63", band, 3); c.oval(48, 50, 44, 15, shade); c.oval(48, 49, 44, 15, lit); c.oval(48, 50, 39, 12, filling)
        }
        func scallions(_ at: [(CGFloat, CGFloat)]) { for (x, y) in at { c.dot(x, y, 2.3, Self.leafShade); c.dot(x, y, 1.1, 0xc9ec9a) } }
        func noodles(_ lit: UInt32, _ shade: UInt32, _ width: CGFloat = 4.6) {
            for (d, k) in [("M14 50Q28 38 46 47Q64 56 82 47", 0), ("M16 54Q34 43 50 52Q66 60 78 53", 0), ("M20 45Q36 36 54 43Q68 49 78 43", 1), ("M26 58Q42 50 60 58", 1)] as [(String, Int)] { c.line(d, k == 0 ? shade : lit, width); c.line(d, lit, width * 0.6) }
        }

        switch self {
        case .bankOfChina:
            block(4, 56, 15); block(77, 48, 15); c.oval(48, 86, 40, 2.6, farShade)
            let glass: UInt32 = 0x6fa3c7, glassShade: UInt32 = 0x46789d, pale: UInt32 = 0x9cc6e0
            c.line("M44 22V3M52 22V3", 0xdfe7ec, 2)
            c.shape("M48 86V14L66 32V86Z", glassShade); c.shape("M30 86V46L48 28V86Z", glass); c.shape("M37 21L48 10V36L37 46Z", pale); c.shape("M48 10L59 21V40L48 30Z", glass); c.shape("M30 46L48 28V46Z", pale)
            c.line("M30 46L48 64L30 82M48 28V86M48 46L66 64L48 82M48 64L66 46M48 64L30 46M30 82L48 64L66 82M48 46L37 35M48 30L59 40M30 64L48 46L66 64", 0xf4f9fc, 1.9)
            c.line("M30 86V46L37 39V21L48 10L59 21V25L66 32V86", 0xf4f9fc, 2.2); c.box(26, 82, 44, 5, 1, 0xa9a49a)

        case .springBamboo:
            block(6, 50, 16); block(75, 44, 15); c.oval(48, 86, 42, 2.6, farShade)
            solid("M33 86Q29 58 36 38Q42 18 48 4Q54 18 60 38Q67 58 63 86Z", 0xa9c6d8, 0x6f95ae, dx: 9, dy: 0)
            c.line("M37 85Q33 58 39.500 38Q44 22 48 8M42.500 85Q40 58 44 38Q46.500 22 48 8M48 85V8M53.500 85Q56 58 52 38Q49.500 22 48 8M59 85Q63 58 56.500 38Q52 22 48 8", 0xf1f7fa, 1.5)
            c.line("M33 74L41 85M63 74L55 85M33.500 78Q48 74 62.500 78", 0xf1f7fa, 1.5); c.shape("M43.500 20Q46 10 48 4Q50 10 52.500 20Q48 22 43.500 20Z", 0xe6f0f5)
            for (x, r) in [(22, 6), (74, 6), (30, 4.5)] as [(CGFloat, CGFloat)] { ball(x, 83, r, Self.leaf, Self.leafShade) }

        case .zhuhaiTheatre:
            /// A scallop standing on its hinge.
            func shell(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) {
                solid("M\(x) \(y)Q\(x - r * 1.05) \(y - r * 0.5) \(x - r * 0.98) \(y - r * 1.15)Q\(x - r * 0.72) \(y - r * 2) \(x) \(y - r * 2.05)Q\(x + r * 0.72) \(y - r * 2) \(x + r * 0.98) \(y - r * 1.15)Q\(x + r * 1.05) \(y - r * 0.5) \(x) \(y)Z", lit, shade, dx: r * 0.22, dy: 0)
                for (a, b) in [(-0.84, -1.3), (-0.58, -1.72), (-0.3, -1.95), (0, -2), (0.3, -1.95), (0.58, -1.72), (0.84, -1.3)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y - r * 0.1)Q\(x + a * r * 0.75) \(y - r * 0.6) \(x + a * r) \(y + b * r)", 0xaebfca, 1.5) }
            }
            shell(66, 76, 24, 0xe3ebef, 0xb5c4cd); shell(74, 78, 17, 0xffffff, 0xcbd7de); shell(29, 76, 31, 0xe3ebef, 0xb5c4cd); shell(37, 78, 25, 0xffffff, 0xcbd7de)
            solid("M6 78Q48 70 92 78V84H6Z", 0xe9dfc8, 0xc4b797, dx: 0, dy: 3); for (x, r) in [(12, 5), (55, 5), (88, 4.5)] as [(CGFloat, CGFloat)] { ball(x, 77, r, Self.leaf, Self.leafShade) }
            sea(82); c.line("M12 86H30M62 86H82", foam, 1.6)

        case .xiamenTowers:
            block(2, 60, 13); block(82, 56, 12)
            solid("M20 82Q17 40 38 8Q46 40 44 82Z", 0x74b4d8, 0x427fa6, dx: 7, dy: 0); solid("M52 82Q50 40 60 8Q80 40 77 82Z", 0x74b4d8, 0x427fa6, dx: 7, dy: 0)
            for y in stride(from: 28, through: 76, by: 8) as StrideThrough<CGFloat> { let k = (y - 8) / 74, l = 38 - 18 * (1 - (1 - k) * (1 - k)) + 1, r = 44 - 3 * (1 - k); c.line("M\(l + 1) \(y)H\(r - 1)M\(97 - r) \(y)H\(96 - l)", 0xbfe0f0, 1.5) }
            c.line("M20 82Q17 40 38 8M77 82Q80 40 60 8", 0xf4fafd, 2.6); c.line("M38 8Q46 40 44 82M60 8Q50 40 52 82", 0xdcecf4, 1.6)
            c.box(14, 76, 68, 7, 1.5, 0xe3e8ea); sea(81); c.line("M8 86H24M58 85H78", foam, 1.8)
            solid("M40 80H58L54 86H44Z", 0xffffff, 0xccd8df, dx: 2, dy: 0); c.line("M49 80V66", Self.bark, 1.6); c.shape("M50 66L58 78H50Z", Self.red)

        case .jianghanguan:
            let stone: UInt32 = 0xcfc7b8, stoneShade: UInt32 = 0xa0978a
            c.oval(48, 86, 46, 2.8, 0xa9a49a)
            solid("M36 46V20H60V46Z", stone, stoneShade, dx: 5, dy: 0); c.box(33, 18, 30, 4, 1, 0xe3dccf); solid("M39 18V11H57V18Z", stone, stoneShade, dx: 4, dy: 0); solid("M39 11Q40 3 48 3Q56 3 57 11Z", 0x6f8f86, 0x4e6b63, dx: 4, dy: 0); c.line("M48 3V-1", 0x4e6b63, 2)
            c.dot(48, 31, 8, 0x5b544a); c.dot(48, 31, 6.4, 0xffffff); c.line("M48 31V26.500M48 31L51.500 33", 0x2b2622, 1.6)
            solid("M6 86V48H90V86Z", stone, stoneShade, dx: 6, dy: 0); c.box(3, 44, 90, 5, 1, 0xe3dccf); c.box(5, 82, 86, 4, 0.6, 0x8f8679)
            for x in stride(from: 29, through: 64, by: 9.4) as StrideThrough<CGFloat> { c.box(x, 51, 5, 31, 1, 0xefe9dd); c.box(x + 3.4, 51, 1.6, 31, 0, stoneShade) }
            for x in [35, 44.4, 53.8] as [CGFloat] { c.box(x, 54, 3, 10, 0.6, 0x56646e); c.box(x, 70, 3, 12, 0.6, 0x56646e) }
            for x in [11, 19, 72, 80] as [CGFloat] { c.box(x, 53, 5, 9, 1, 0x56646e); c.box(x, 67, 5, 10, 1, 0x56646e) }

        case .goldenHorse:
            c.oval(48, 85, 46, 3.4, 0xc9c2b2)
            func eaves(_ x: CGFloat, _ y: CGFloat, _ half: CGFloat) { solid("M\(x - half) \(y)Q\(x - half * 0.6) \(y - 2) \(x - half * 0.5) \(y - 9)H\(x + half * 0.5)Q\(x + half * 0.6) \(y - 2) \(x + half) \(y)L\(x + half * 0.9) \(y + 3)H\(x - half * 0.9)Z", 0xf2b632, 0xc98a1b, dx: 4, dy: 1.5); c.box(x - half * 0.74, y + 3, half * 1.48, 4, 0.6, 0x2f8f6b) }
            for x in [10, 31, 60, 81] as [CGFloat] { let top: CGFloat = x == 10 || x == 81 ? 42 : 26; c.box(x, top, 5.6, 44 + 42 - top - 2, 1, Self.red); c.box(x + 3.6, top, 2, 44 + 42 - top - 2, 0, Self.redShade); c.box(x - 2, 77, 9.6, 8, 1.5, Self.marble); c.box(x + 5, 77, 2.6, 8, 1, Self.marbleShade) }
            c.box(12, 46, 22, 8, 1, 0x2a6fb5); c.box(62, 46, 22, 8, 1, 0x2a6fb5); c.line("M15 50H31M65 50H81", Self.gold, 1.8); c.box(33, 27, 30, 13, 1, 0x2a6fb5); c.box(38, 29, 20, 9, 1, 0x7d2c22); c.line("M42 33.500H54", Self.gold, 2.6); c.box(33, 40, 30, 5, 0.6, 0x2f8f6b)
            eaves(23, 42, 20); eaves(73, 42, 20); eaves(48, 22, 27); c.line("M37 13H59", 0xc98a1b, 2.4); c.dot(48, 11, 2.6, Self.gold)
            // The golden horse.
            c.line("M41 70V82M45.500 70V82M53 70V82M57 70V82", Self.goldShade, 2.8); solid("M39 64Q46 60 57 62Q62 68 57 72H42Q36 72 39 64Z", Self.gold, Self.goldShade, dx: 3, dy: 2); solid("M52 66L56 52L59 49L66 57L63 60L60 58L59 68Z", Self.gold, Self.goldShade, dx: 2); c.line("M39 65Q34 68 35 76M55 53L51 62", Self.goldShade, 2.6)

        case .goubuli:
            plate(74)
            func bun(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                solid("M\(x - 22 * k) \(y)Q\(x - 23 * k) \(y - 20 * k) \(x - 5 * k) \(y - 27 * k)Q\(x) \(y - 31 * k) \(x + 5 * k) \(y - 27 * k)Q\(x + 23 * k) \(y - 20 * k) \(x + 22 * k) \(y)Q\(x) \(y + 7 * k) \(x - 22 * k) \(y)Z", 0xfffaf0, 0xe3d8c3, dx: 5 * k, dy: 2 * k)
                for a in [-18, -11, -4, 4, 11, 18] as [CGFloat] { c.line("M\(x + a * 0.16 * k) \(y - 26 * k)Q\(x + a * 0.9 * k) \(y - 21 * k) \(x + a * k) \(y - 9 * k)", 0xcfc1a6, 1.7 * k) }
                c.dot(x, y - 27 * k, 2.4 * k, 0xcfc1a6)
            }
            bun(29, 56, 0.95); bun(67, 56, 0.95); bun(33, 76, 1)
            solid("M52 76Q51 58 66 52Q84 54 86 74Q80 82 68 82Q56 82 52 76Z", 0xfffaf0, 0xe3d8c3, dx: 4, dy: 2); solid("M58 75Q58 63 69 60Q80 63 80 74Q69 80 58 75Z", 0xa86440, 0x7c4429, dx: 3, dy: 2); scallions([(65, 69), (73, 67), (71, 74)]); steam(30, 48, 66, y: 24)

        case .liangpi:
            bowl(china, chinaShade, band: 0x2f62b5, 0xd8442a)
            for (d, k) in [("M13 49Q30 34 48 46Q66 58 83 46", 0), ("M16 55Q34 42 52 53Q68 62 80 53", 1), ("M18 44Q38 30 56 41Q70 48 79 42", 1), ("M26 59Q44 49 62 59", 0), ("M28 39Q46 30 66 38", 0)] as [(String, Int)] { c.line(d, 0xd9c99f, 8); c.line(d, k == 0 ? 0xfbf4df : 0xf4e8c6, 6) }
            c.line("M34 34L52 30M32 38L54 33M38 29L50 36M62 33L46 27", 0x6cc24a, 2.4); c.line("M35 35.500L53 31.500", 0xc9ec9a, 1.2)
            for (x, y) in [(64, 47), (70, 42), (27, 48)] as [(CGFloat, CGFloat)] { c.box(x - 4, y - 4, 8, 7, 1.5, 0xb98a48); c.box(x - 4, y - 4, 6.4, 5.4, 1.5, 0xe0b46c); c.dot(x - 1, y - 1.6, 0.9, 0xb98a48) }
            for (x, y, r) in [(40, 46, 3), (52, 50, 3.4), (34, 55, 2.4), (60, 56, 2.6), (46, 40, 2.2), (74, 49, 2)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, 0xd8331f) }; for (x, y) in [(41, 52), (57, 45), (48, 56), (30, 43)] as [(CGFloat, CGFloat)] { c.oval(x, y, 1.5, 1, 0xfff6dd) }
            c.line("M64 36L90 6M70 38L94 12", 0xb07a45, 3)

        case .hulatang:
            bowl(0x4a78b0, 0x335a8a, band: 0xf4f6f8, 0x9a5427); c.oval(46, 48, 34, 9, 0xb4672f)
            for (x, y, t) in [(30, 46, -20), (46, 52, 15), (62, 46, -10), (40, 43, 30)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: t); g.box(x - 6, y - 3, 12, 6, 2, 0x6a3319); g.box(x - 6, y - 3, 9.5, 4.4, 2, 0x8a4a29) }
            c.line("M22 50Q27 54 34 51M52 44Q58 41 62 51M66 52Q72 50 76 47", 0xe9c98a, 2.4); for (x, y) in [(36, 52), (55, 49), (25, 46), (70, 47), (48, 46)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.1, 0x2b1a10) }
            scallions([(33, 49), (52, 55), (58, 43), (71, 51)]); c.shape("M44 41Q50 36 55 41Q50 45 44 41Z", Self.leaf)
            c.line("M68 46L88 20", 0xe6ecef, 4); c.line("M69 44.500L88 20", 0xb9c6cd, 1.4); steam(26, 44, 62, y: 30)

        case .pepperFishHead:
            c.oval(48, 69, 47, 19, chinaShade); c.oval(48, 66, 47, 19, china); c.oval(48, 66, 40, 15, 0xd98238)
            c.shape("M16 66Q10 58 20 54L30 68ZM84 66Q90 58 78 54L68 68Z", Self.leaf)
            // The head, in profile.
            solid("M8 58Q14 40 36 30Q58 20 78 34Q90 48 84 70Q62 80 36 74Q20 72 14 66L24 61Z", 0xa9b4ac, 0x76837b, dx: 4, dy: 4); c.shape("M15 66L26 61Q40 66 52 74Q30 76 15 66Z", 0xe9e4d4)
            c.line("M9 58Q16 62 26 61", 0x56625b, 2); c.line("M58 34Q50 52 58 72", 0x56625b, 2.4); c.dot(30, 45, 6.4, 0xffffff); c.dot(29.4, 45, 3.6, 0x23292e); c.dot(28.2, 43.8, 1.1, 0xffffff)
            solid("M40 36Q50 24 66 27Q82 32 88 48Q90 62 80 66Q66 66 62 56Q50 58 46 48Q38 46 40 36Z", 0xe23a22, 0xb02414, dx: 3, dy: 3)
            for i in 0..<20 { let x = 47 + CGFloat((i * 29) % 37), y = 32 + CGFloat((i * 17) % 20) + CGFloat((i * 29) % 37) * 0.28, g = c.about(x, y, turn: Double(i * 47 % 180)); g.box(x - 2.6, y - 1.4, 5.2, 2.8, 1, i % 4 == 0 ? 0xffb13d : i % 3 == 0 ? 0xa81d10 : 0xff6a45) }
            scallions([(50, 40), (62, 33), (74, 42), (68, 54), (82, 56), (58, 48)]); steam(24, 42, y: 24)

        case .maoPork:
            solid("M8 54H88L80 80Q78 86 70 86H26Q18 86 16 80Z", 0x6a4534, 0x472c20, dx: 10, dy: 0); c.line("M8 58Q2 58 3 64Q4 69 12 68M88 58Q94 58 93 64Q92 69 84 68", 0x472c20, 4); c.oval(48, 54, 41, 12, 0x472c20); c.oval(48, 53, 41, 12, 0x80563f); c.oval(48, 54, 35, 9, 0x5a1f12)
            /// A cube of belly: skin, fat, lean, fat.
            func cube(_ x: CGFloat, _ y: CGFloat, _ t: Double) {
                let g = c.about(x, y, turn: t); g.box(x - 10, y - 9, 20, 18, 3.5, 0x7d2413); g.box(x - 10, y - 9, 17, 16, 3.5, 0xc2492a); g.box(x - 9, y - 3.4, 15.5, 3.4, 1.4, 0xf6cf9f); g.box(x - 9, y + 3, 15.5, 2.4, 1, 0xf0b884); g.line("M\(x - 6) \(y - 6.4)H\(x + 2)", 0xff9a6e, 1.8)
            }
            cube(24, 50, -6); cube(46, 53, 4); cube(69, 50, 8); cube(34, 37, 6); cube(57, 36, -7); cube(46, 23, 3)
            scallions([(44, 14), (36, 30), (59, 29), (26, 43), (68, 43), (52, 47)]); steam(18, 78, y: 26)

        case .wontonNoodles:
            bowl(china, chinaShade, band: Self.red, 0xf0c069); noodles(0xffdf7d, 0xdca93a, 3.4); c.line("M22 52Q38 46 54 55M30 46Q46 40 62 47M36 57Q50 50 70 55", 0xe9bb4e, 1.6)
            for (x, y, t) in [(30, 42, -12), (51, 36, 4), (68, 45, 14)] as [(CGFloat, CGFloat, Double)] {
                let g = c.about(x, y, turn: t); g.solid("M\(x - 12) \(y + 3)Q\(x - 15) \(y - 5) \(x - 8) \(y - 7)Q\(x - 4) \(y - 14) \(x + 4) \(y - 12)Q\(x + 7) \(y - 9) \(x + 10) \(y - 6)Q\(x + 15) \(y - 1) \(x + 11) \(y + 5)Q\(x) \(y + 11) \(x - 12) \(y + 3)Z", 0xfff1d6, 0xe3c794, dx: 3, dy: 2)
                g.oval(x - 1, y, 6.4, 4.6, 0xff9f7c); g.line("M\(x - 5) \(y - 1)Q\(x - 1) \(y + 3) \(x + 3) \(y - 1)", 0xffd0ba, 1.4); g.line("M\(x - 5) \(y - 7)Q\(x - 2) \(y - 5) \(x - 2) \(y - 3)M\(x + 3) \(y - 8)Q\(x + 1) \(y - 5) \(x + 3) \(y - 3)", 0xd2b47d, 1.4)
            }
            c.line("M40 52L50 47M44 55L54 51M60 55L66 52", Self.leaf, 2.4); c.line("M77 42L91 18", 0xb9c6cd, 5); c.line("M76.500 41.500L90.500 17.500", 0xe6ecef, 3.4); steam(28, 46, y: 22)

        case .chaoshanBeef:
            c.oval(48, 84, 34, 4, 0x4a525c); c.box(22, 74, 52, 10, 3, 0x5d6772); for x in [34, 42, 50, 58] as [CGFloat] { c.shape("M\(x) 75Q\(x - 3) 70 \(x + 2) 66Q\(x + 7) 70 \(x + 4) 75Z", 0xff8c2e) }
            solid("M10 42H86L80 66Q78 70 72 70H24Q18 70 16 66Z", 0xd7dfe3, 0xa3b0b8, dx: 10, dy: 0); c.line("M10 46H3V54H13M86 46H93V54H83", 0x8a98a1, 3.4); c.oval(48, 42, 39, 11, 0xa3b0b8); c.oval(48, 41, 39, 11, 0xe9eef0); c.oval(48, 42, 34, 8.6, 0xf1d69a)
            for (x, y) in [(22, 42), (74, 43), (36, 47), (62, 38)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.8, 0xfff1cb) }; scallions([(28, 39), (68, 46), (44, 46)])
            // Beef in a wire ladle.
            c.line("M64 36L90 6", 0x9aa7b0, 3); c.oval(54, 38, 15, 6, 0x8a98a1); c.oval(54, 37, 12.6, 4.6, 0xc9d3d8)
            for (x, y, t) in [(46, 34, -14), (55, 31, 6), (63, 34, 18)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: t); g.solid("M\(x - 8) \(y + 4)Q\(x - 9) \(y - 5) \(x - 1) \(y - 6)Q\(x + 9) \(y - 5) \(x + 8) \(y + 4)Q\(x) \(y + 7) \(x - 8) \(y + 4)Z", 0xd6473f, 0xa32c28, dx: 2, dy: 2); g.line("M\(x - 4) \(y + 1)Q\(x) \(y - 3) \(x + 4) \(y)", 0xffc9bd, 1.5) }
            steam(20, 34, y: 28); c.oval(16, 80, 15, 5, chinaShade); c.oval(16, 78, 15, 5, china)
            for (x, t) in [(8, -20), (14, -6), (20, 8), (25, 22)] as [(CGFloat, Double)] { let g = c.about(x, 78, turn: t); g.oval(x, 74, 4.6, 6, 0xa32c28); g.oval(x - 0.6, 73.4, 3.8, 5.2, 0xd6473f); g.line("M\(x - 1) 70V77", 0xffc9bd, 1.3) }

        case .mangoSago:
            c.oval(48, 85, 22, 3.4, 0xb9cdd6); c.box(45, 68, 6, 16, 1, 0xd5e6ee); c.oval(48, 84, 17, 3, 0xe9f4f9)
            solid("M14 34H82Q80 66 54 72H42Q16 66 14 34Z", 0xffc936, 0xea9d17, dx: 8, dy: 0); c.shape("M15 42Q30 48 48 43Q66 38 81 43Q82 38 82 34H14Q14 38 15 42Z", 0xfff3d2)
            for (x, y) in [(24, 50), (34, 56), (30, 62), (46, 52), (56, 58), (44, 64), (66, 51), (70, 57), (58, 66), (52, 47)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.5, 0xffe9a8); c.dot(x - 0.7, y - 0.7, 1, 0xffffff) }
            c.line("M20 42Q22 58 34 66", 0xffe48f, 3)
            c.oval(48, 34, 35, 9, 0xd8e7ee); c.oval(48, 34, 31.5, 7, 0xfff3d2)
            for (x, y, t) in [(32, 28, -12), (46, 24, 8), (60, 28, 16), (40, 34, 4), (54, 34, -8)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: t); g.box(x - 6.5, y - 6, 13, 12, 2.5, 0xef9a12); g.box(x - 6.5, y - 6, 10.6, 9.6, 2.5, 0xffb92a); g.line("M\(x - 3) \(y - 3)H\(x + 1)", 0xffe08a, 1.6) }
            for (x, y, t) in [(68, 30, 30), (26, 34, -40), (70, 35, -10)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: t).oval(x, y, 5.6, 2.6, 0xff8f86); c.about(x, y, turn: t).oval(x - 1, y - 0.6, 3.4, 1.2, 0xffc2ba) }
            c.shape("M46 18Q38 10 44 2Q54 6 48 18Z", Self.leaf); c.shape("M48 18Q52 6 64 8Q62 18 48 18Z", Self.leafShade)

        case .steamPotChicken:
            let clay: UInt32 = 0x9a5138, clayShade: UInt32 = 0x6b3323
            c.oval(48, 86, 32, 3, 0xc9c2b2); solid("M8 46H88Q92 72 70 85H26Q4 72 8 46Z", clay, clayShade, dx: 12, dy: 0)
            c.line("M9 54Q1 54 2 61Q4 68 13 66M87 54Q95 54 94 61Q92 68 83 66", clayShade, 5); c.line("M22 66Q32 58 40 66Q48 74 56 66Q64 58 74 66", 0xe8c08a, 2.4); c.dot(40, 75, 2, 0xe8c08a); c.dot(56, 75, 2, 0xe8c08a)
            c.oval(48, 46, 41, 14, clayShade); c.oval(48, 45, 41, 14, 0xb5694c); c.oval(48, 46, 35, 11, 0xf3d489)
            for (x, y, t) in [(24, 44, -20), (34, 52, 10), (64, 52, -10), (73, 44, 20), (34, 39, 5), (62, 39, -8)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: t); g.solid("M\(x - 9) \(y + 2)Q\(x - 9) \(y - 6) \(x) \(y - 6)Q\(x + 9) \(y - 6) \(x + 9) \(y + 1)Q\(x) \(y + 7) \(x - 9) \(y + 2)Z", 0xfbe6b8, 0xdcb36a, dx: 3, dy: 2); g.line("M\(x - 4) \(y - 2)Q\(x) \(y - 4) \(x + 4) \(y - 2)", 0xfff8e4, 1.6) }
            // The spout the steam comes up by.
            solid("M40 50L43 26H53L56 50Q48 54 40 50Z", 0xb5694c, clayShade, dx: 4, dy: 0); c.oval(48, 26, 6, 2.6, 0xc98062); c.oval(48, 26, 3.6, 1.5, 0x3a1a12)
            c.line("M48 23Q43 17 48 12Q53 7 48 1M38 20Q34 15 38 10M58 20Q62 15 58 10", 0xc8d6dc, 3); for (x, y) in [(28, 50), (70, 49), (57, 55), (41, 54)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2, 0xe0452f) }; scallions([(46, 56), (26, 39), (70, 39)])

        case .yanbianNoodles:
            bowl(0xe2e9ed, 0xa9b7c0, band: 0xc3ced5, 0xc98a4a); noodles(0xa98563, 0x77573c, 3.6)
            solid("M26 46Q32 30 48 30Q64 31 70 46Q58 54 48 53Q34 54 26 46Z", 0xa98563, 0x77573c, dx: 4, dy: 3); c.line("M31 43Q42 33 58 37M34 48Q46 39 65 45M44 50Q54 44 62 49", 0x77573c, 1.5)
            for (x, t) in [(25, -14), (33, -4)] as [(CGFloat, Double)] { let g = c.about(x, 44, turn: t); g.oval(x, 44, 7.4, 5, 0x7a4030); g.oval(x - 0.6, 43.2, 6.2, 3.9, 0xa8604a); g.line("M\(x - 4) 43Q\(x) 41 \(x + 4) 43", 0xe3b39c, 1.3) }
            c.line("M58 48L74 41M60 51L77 44M62 54L78 47", Self.leafShade, 3); c.line("M58 47.500L74 40.500M60 50.500L77 43.500", 0xc9ec9a, 1.6)
            solid("M62 38Q70 30 78 37Q74 43 66 42Z", 0xe2452c, 0xb02b18, dx: 2, dy: 2); c.line("M66 38Q70 35 74 38", 0xffa58a, 1.4)
            c.oval(48, 31, 9.4, 7.4, 0xd9d2c2); c.oval(47.4, 30.2, 8.6, 6.6, 0xffffff); c.dot(47.4, 30.6, 4, 0xf7a928); c.dot(46.4, 29.6, 1.4, 0xffd474)
            for (x, y, t) in [(20, 52, 12), (40, 57, -14), (70, 57, 8)] as [(CGFloat, CGFloat, Double)] { let g = c.about(x, y, turn: t); g.box(x - 4.5, y - 4, 9, 8, 1.8, 0xb9dff0); g.box(x - 4.5, y - 4, 6.6, 5.8, 1.8, 0xeaf8fe) }
            for (x, y) in [(38, 37), (56, 41), (52, 48), (41, 46)] as [(CGFloat, CGFloat)] { c.oval(x, y, 1.5, 1, 0xfff6dd) }
        default: break
        }
    }
}
