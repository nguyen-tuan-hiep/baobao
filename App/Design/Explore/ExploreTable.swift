import SwiftUI

/// Explore's food and drink: the third set.
extension ExploreArt {
    func drawTable(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let china: UInt32 = 0xf8f6f0, chinaShade: UInt32 = 0xd6d2c6, blue: UInt32 = 0x2f62b5, noodle: UInt32 = 0xf7dfa0, noodleShade: UInt32 = 0xd9b565
        func steam(_ xs: CGFloat..., y: CGFloat = 26) { for x in xs { c.line("M\(x) \(y)Q\(x - 4) \(y - 5) \(x) \(y - 10)Q\(x + 4) \(y - 15) \(x) \(y - 20)", 0xc8d6dc, 3) } }
        /// A bowl, its band and what fills it to the brim, at y 50.
        func bowl(_ lit: UInt32, _ shade: UInt32, band: UInt32, _ filling: UInt32) {
            solid("M4 50H92Q90 76 68 84H28Q6 76 4 50Z", lit, shade, dx: 11, dy: 0); c.box(31, 82, 34, 6, 2, shade)
            c.line("M10 63Q48 80 86 63", band, 3); c.oval(48, 50, 44, 15, shade); c.oval(48, 49, 44, 15, lit); c.oval(48, 50, 39, 12, filling)
        }
        func plate(_ y: CGFloat = 78) { c.oval(48, y + 3, 46, 9, chinaShade); c.oval(48, y, 46, 9, china); c.oval(48, y, 37, 6.4, 0xe9e5da) }
        func strands(_ lit: UInt32, _ shade: UInt32) {
            for (d, k) in [("M14 50Q28 38 46 47Q64 56 82 47", 0), ("M16 54Q34 43 50 52Q66 60 78 53", 0), ("M20 45Q36 36 54 43Q68 49 78 43", 1), ("M26 58Q42 50 60 58", 1)] as [(String, Int)] { c.line(d, k == 0 ? shade : lit, 4.6); c.line(d, lit, 2.8) }
        }
        func scallions(_ at: [(CGFloat, CGFloat)]) { for (x, y) in at { c.dot(x, y, 2.3, Self.leafShade); c.dot(x, y, 1.1, 0xc9ec9a) } }

        switch self {
        case .dandanNoodles:
            bowl(0x3d4653, 0x2a313b, band: Self.red, 0xc93d22); strands(noodle, noodleShade)
            solid("M34 44Q38 33 49 33Q61 34 64 45Q56 53 47 52Q38 51 34 44Z", 0x9a5533, 0x70391f, dx: 4, dy: 3)
            for (x, y) in [(42, 41), (50, 38), (57, 43), (47, 47)] as [(CGFloat, CGFloat)] { c.oval(x, y, 3, 2, 0xe9b672) }
            scallions([(30, 50), (66, 53), (54, 34), (39, 37), (72, 47)]); c.line("M62 48L92 14M69 50L95 20", 0xb07a45, 3); steam(28, 46)

        case .riceRoll:
            plate()
            c.oval(48, 77, 36, 6, 0x8a4a22)
            for (x, y) in [(26, 58), (48, 62), (70, 58)] as [(CGFloat, CGFloat)] {
                solid("M\(x - 14) \(y + 4)Q\(x - 14) \(y - 10) \(x) \(y - 11)Q\(x + 14) \(y - 10) \(x + 14) \(y + 4)L\(x + 13) \(y + 16)H\(x - 13)Z", 0xfffaf0, 0xe1d6c0, dx: 5, dy: 2)
                c.oval(x, y - 3, 7, 3.6, 0xf59a78); c.line("M\(x - 9) \(y + 6)Q\(x) \(y + 1) \(x + 9) \(y + 6)M\(x - 9) \(y + 11)Q\(x) \(y + 7) \(x + 9) \(y + 11)", 0xe9dcc4, 1.8)
                c.line("M\(x - 10) \(y + 3)Q\(x - 5) \(y + 7) \(x - 7) \(y + 14)M\(x + 4) \(y + 2)Q\(x + 9) \(y + 7) \(x + 6) \(y + 14)", 0x8a4a22, 2.6)
            }
            scallions([(32, 66), (54, 70), (76, 66), (43, 58)]); steam(34, 62, y: 38)

        case .charSiu:
            plate()
            c.shape("M12 72Q20 62 30 68Q26 78 14 78ZM84 72Q76 62 66 68Q70 78 82 78Z", Self.leaf)
            for (i, x) in [18, 30, 42, 54, 66].enumerated() as EnumeratedSequence<[CGFloat]> {
                let y = 48 - CGFloat(i % 2) * 2
                solid("M\(x) \(y + 26)L\(x - 2) \(y + 6)Q\(x + 1) \(y - 6) \(x + 12) \(y - 6)Q\(x + 20) \(y - 3) \(x + 19) \(y + 8)L\(x + 16) \(y + 28)Z", 0xb5281e, 0x7e1711, dx: 3, dy: 2)
                c.shape("M\(x + 2) \(y + 24)L\(x + 1) \(y + 8)Q\(x + 4) \(y - 1) \(x + 11) \(y - 1)Q\(x + 15) \(y + 1) \(x + 14.5) \(y + 8)L\(x + 12) \(y + 25)Z", 0xf0a184); c.line("M\(x + 5) \(y + 18)Q\(x + 5) \(y + 8) \(x + 10) \(y + 5)", 0xffd0bb, 2)
            }
            c.line("M20 42Q48 34 78 42", 0xff7a5c, 2.4); steam(36, 58, y: 34)

        case .wenchangChicken:
            plate(); c.shape("M8 76Q14 64 26 68L70 68Q84 64 88 76Q48 88 8 76Z", 0x8fcf5c)
            solid("M12 68Q12 46 36 42Q66 36 80 50Q88 60 82 72Q48 80 12 68Z", 0xffdf94, 0xe0ab4d, dx: 5, dy: 4)
            for x in [28, 40, 52, 64] as [CGFloat] { c.line("M\(x) 43Q\(x + 5) 56 \(x + 2) 74", 0xc98f36, 1.8) }
            solid("M70 52Q82 36 90 44Q94 52 82 62Z", 0xffdf94, 0xe0ab4d, dx: 3); c.line("M87 46L94 36", 0xfdf6e8, 4); c.line("M20 56Q28 48 38 47", 0xfff3cf, 3)
            c.oval(26, 30, 15, 5, chinaShade); c.oval(26, 28, 15, 5, china); c.oval(26, 28, 11, 3.2, 0xc8571f); scallions([(22, 28), (29, 27)])

        case .stinkyTofu:
            plate(80)
            for (x, y) in [(20, 58), (42, 62), (64, 58), (31, 42), (53, 42), (42, 26)] as [(CGFloat, CGFloat)] {
                c.box(x, y, 21, 19, 4, 0x25282b); c.box(x, y, 18.5, 15.5, 4, 0x44494d); c.line("M\(x + 4) \(y + 4)H\(x + 11)", 0x6d7478, 2); c.oval(x + 9.5, y + 8, 4.5, 3.2, 0xd6391f)
            }
            scallions([(36, 46), (58, 47), (26, 64), (70, 63), (50, 31), (47, 68)]); c.line("M64 34L92 8", 0xc58a55, 3)
            c.line("M20 22Q14 16 20 10Q26 4 20 0M74 32Q69 27 74 21", 0xb9cf8f, 3)

        case .hotDryNoodles:
            solid("M12 42H84L76 84Q75 88 70 88H26Q21 88 20 84Z", 0xfdf3df, 0xdcc9a3, dx: 10, dy: 0); c.shape("M15 58H81L78.500 71H17.500Z", Self.red); c.dot(48, 64.5, 5, Self.gold)
            c.oval(48, 42, 37, 12, 0xdcc9a3); c.oval(48, 41, 37, 12, 0xfdf3df); c.oval(48, 42, 32, 9.5, 0xb77836)
            for d in ["M18 42Q30 28 46 37Q62 46 77 38", "M22 46Q36 34 52 43Q64 49 74 45", "M26 36Q40 26 56 33Q66 38 72 34", "M32 48Q46 42 60 48"] { c.line(d, 0xb9812f, 5); c.line(d, 0xe7b45c, 3) }
            c.shape("M36 34Q46 24 60 30Q58 40 46 41Q38 40 36 34Z", 0x8f5a2c); scallions([(30, 36), (64, 40), (52, 28), (44, 45), (70, 36)])
            c.line("M58 34L84 4M65 36L91 10", 0xb07a45, 3)

        case .luosifen:
            bowl(china, chinaShade, band: Self.red, 0xe2622d); strands(0xfffdf4, 0xe3d9c2)
            solid("M58 42Q66 32 78 38Q82 46 72 52Q60 50 58 42Z", 0xf2c04f, 0xc78f28, dx: 3); c.line("M62 43Q68 38 76 42", 0xfbe09a, 2)
            for x in [20, 27, 34] as [CGFloat] { c.line("M\(x) 52L\(x + 6) 42", 0xd8b04e, 3.4) }
            // A river snail, for the broth.
            solid("M36 40Q36 22 50 20Q64 22 62 36Q58 46 46 46Q38 46 36 40Z", 0x7b6a4a, 0x55472e, dx: 4, dy: 2); c.line("M42 40Q40 28 50 27Q58 29 56 36Q52 41 48 38Q47 34 51 34", 0xc2ab7c, 2.4)
            scallions([(66, 54), (44, 56), (30, 57)]); steam(22, 76, y: 30)

        case .bigPlateChicken:
            c.oval(48, 74, 47, 14, chinaShade); c.oval(48, 70, 47, 14, china); c.line("M6 72Q48 92 90 72", blue, 2); c.oval(48, 69, 39, 10.5, 0xb5431d)
            for (x, y, k) in [(24, 62, 1), (46, 56, 1.15), (70, 61, 1), (35, 70, 0.95), (59, 70, 1)] as [(CGFloat, CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k); b.solid("M-12 3Q-12 -9 0 -10Q12 -9 12 2Q8 9 -2 8Q-11 8 -12 3Z", 0xd9803a, 0xa4541d, dx: 4, dy: 2); b.line("M-7 -2Q-3 -6 3 -6", 0xf5b26b, 2)
            }
            for (x, y) in [(14, 67), (35, 57), (59, 55), (82, 67), (48, 74)] as [(CGFloat, CGFloat)] { c.box(x - 6, y - 5, 12, 10, 3, 0xd3a23d); c.box(x - 6, y - 5, 10.5, 8, 3, 0xf6d06f) }
            c.line("M25 52Q32 46 38 50M62 48Q70 46 75 52", Self.leaf, 4.5); c.line("M44 48L54 44M68 72L78 69M20 73L30 77", Self.red, 4.5); steam(32, 50, 68, y: 36)

        case .naan:
            for (x, y, r) in [(62, 38, 30), (36, 56, 32)] as [(CGFloat, CGFloat, CGFloat)] {
                ball(x, y, r, 0xe9a84c, 0xb87326); ball(x, y, r - 7, 0xf8d58d, 0xe9bb66)
                for k in 0..<8 { let a = Double(k) * .pi / 4; c.dot(x + (r - 14) * cos(a), y + (r - 14) * sin(a), 2, 0xc58534) }
                for k in 0..<5 { let a = Double(k) * .pi * 0.4 + 0.3; c.dot(x + 7 * cos(a), y + 7 * sin(a), 1.8, 0xc58534) }
                for k in 0..<9 { let a = Double(k) * 0.7 + 0.2; c.oval(x + (r - 10) * cos(a), y + (r - 9.500) * sin(a), 1.7, 1.1, 0xfffbe9) }
            }

        case .mooncake:
            let crust: UInt32 = 0xd98b35, crustShade: UInt32 = 0xa65e1a
            solid("M6 44Q2 36 10 34Q10 24 20 24Q26 16 35 21Q44 15 50 23Q60 22 61 32Q69 36 64 44V66Q60 78 35 78Q10 78 6 66Z", crust, crustShade, dx: 6, dy: 6)
            c.line("M12 56V70M22 60V75M35 62V77M48 60V75M58 56V70", crustShade, 2); c.oval(35, 40, 23, 13, 0xeba850); Flat.blossom(c, 35, 40, 9, crustShade, heart: 0xeba850); c.line("M15 40Q18 30 35 28Q52 30 55 40Q52 51 35 52Q18 51 15 40Z", crustShade, 1.6)
            // A cut piece shows the yolk.
            solid("M50 86L56 58Q74 50 92 60L94 78Q76 90 50 86Z", crust, crustShade, dx: 3); c.shape("M54 82L59 62Q74 56 88 63L90 76Q74 85 54 82Z", 0x7a3d1c); ball(74, 71, 8, 0xffa01f, 0xdd7a0c)

        case .yangzhouRice:
            bowl(china, chinaShade, band: blue, 0xf9e3a6)
            solid("M10 50Q14 22 48 18Q82 22 86 50Q68 60 48 60Q28 60 10 50Z", 0xfbe9b8, 0xe3c47a, dx: 7, dy: 3)
            for (x, y) in [(26, 36), (36, 28), (48, 25), (60, 30), (70, 38), (22, 46), (34, 42), (46, 38), (58, 44), (76, 48), (42, 52), (62, 54), (30, 53)] as [(CGFloat, CGFloat)] { c.oval(x, y, 2.8, 1.6, 0xffffff) }
            for (x, y) in [(30, 32), (53, 34), (66, 47), (38, 48), (20, 50)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, Self.leaf) }
            for (x, y) in [(42, 32), (64, 36), (28, 42), (52, 51)] as [(CGFloat, CGFloat)] { c.box(x - 2.5, y - 2.5, 5, 5, 1, 0xe8574a) }
            for (x, y) in [(56, 25), (74, 43), (46, 45)] as [(CGFloat, CGFloat)] { c.box(x - 3, y - 2, 7, 4.5, 1.5, 0xffc02e) }
            for (x, y) in [(38, 23), (64, 26)] as [(CGFloat, CGFloat)] { c.line("M\(x - 5) \(y + 3)Q\(x - 4) \(y - 5) \(x + 3) \(y - 4)Q\(x + 7) \(y - 1) \(x + 4) \(y + 3)", 0xff9466, 4) }

        case .dongpoPork:
            solid("M10 48H86Q86 78 70 86H26Q10 78 10 48Z", 0xa0522d, 0x74351a, dx: 10, dy: 0); c.box(2, 50, 12, 8, 3, 0x74351a); c.box(82, 50, 12, 8, 3, 0x74351a); c.oval(48, 48, 39, 11, 0x74351a); c.oval(48, 47, 35, 8.5, 0x3f1b0c)
            solid("M22 22H74V48Q48 56 22 48Z", 0x8e2f18, 0x64200f, dx: 6, dy: 0); c.box(22, 27, 52, 5, 0, 0xf4cda0); c.box(22, 37, 52, 4, 0, 0xf4cda0); c.box(68, 22, 6, 28, 0, 0x64200f)
            solid("M22 24L30 12H82L74 24Z", 0xc4491f, 0x9a3214, dx: 4, dy: 2); c.shape("M74 24L82 12V38L74 49Z", 0x7a2712); c.line("M34 16H58", 0xf28b5a, 2.6)
            c.line("M44 24V46M23 24L23 47", 0xe0c27a, 2); c.shape("M50 13Q54 2 66 4Q62 13 50 13Z", Self.leaf); c.line("M10 62Q48 80 86 62", 0xc77a4c, 2.4)

        case .maotai:
            solid("M34 26H62V34Q70 38 70 48V82Q70 88 64 88H32Q26 88 26 82V48Q26 38 34 34Z", 0xfbfaf5, 0xd7d3c7, dx: 8, dy: 0); solid("M36 8H60V28H36Z", Self.red, Self.redShade, dx: 5, dy: 0); c.box(33, 24, 30, 5, 2, Self.redShade)
            c.shape("M26 50H70V76H26Z", Self.red); c.shape("M26 62L70 50V58L26 71Z", 0xffffff); c.line("M26 48.500H70M26 77.500H70", Self.gold, 2); c.line("M60 28Q74 34 70 50M60 28Q68 38 64 52", Self.red, 2.6)
            solid("M78 72H94L91 86H81Z", china, chinaShade, dx: 3, dy: 0); c.oval(86, 72, 8, 2.6, 0xe6f1f3)

        case .tsingtao:
            solid("M22 26V20Q22 16 24 12V4H34V12Q36 16 36 20V28Q46 34 46 46V84Q46 88 42 88H16Q12 88 12 84V46Q12 34 22 28Z", 0x2f9d57, 0x1b713b, dx: 7, dy: 0); c.box(22, 1, 14, 6, 2, Self.gold); c.box(12, 50, 34, 24, 0, china); c.shape("M12 58L46 54V62L12 66Z", 0x1b713b); c.dot(29, 60, 6, Self.gold); c.line("M17 42V48", 0x8fdca8, 3)
            // A mug, full.
            solid("M54 38H84V84Q84 88 80 88H58Q54 88 54 84Z", 0xffc23d, 0xe0951a, dx: 7, dy: 0); c.line("M84 48Q96 48 95 60Q95 72 84 72", 0xd5e8ee, 5); c.line("M62 50V78M71 50V78", 0xffdf8f, 3)
            for (x, y, r) in [(57, 36, 7), (67, 32, 8), (78, 35, 7), (62, 40, 6), (74, 40, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0xffffff, 0xe2e6e4) }

        case .jianbing:
            solid("M20 34L60 12Q78 14 80 30L58 82Q42 92 26 80Q14 60 20 34Z", 0xf3c777, 0xc98f38, dx: 7, dy: 3); c.shape("M60 12Q78 14 80 30Q66 34 56 26Q54 18 60 12Z", 0xfae1a8)
            c.shape("M58 14Q50 6 60 4Q64 8 68 3Q74 6 74 12Q82 10 82 18Q88 22 80 30Q70 26 66 20Z", Self.leaf); c.shape("M62 16L72 8L82 24L72 26Z", 0xe8a13e); c.line("M66 13L78 24", 0xffd98a, 2)
            for (x, y) in [(34, 44), (48, 36), (44, 56), (58, 50), (34, 66), (50, 70), (62, 38)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4.5, 3, 0xffe9ad); c.dot(x + 3, y + 5, 1.4, Self.leafShade) }
            solid("M16 52L66 60L58 84Q42 94 24 82Q16 70 16 52Z", 0xf6f1e4, 0xd7cdb5, dx: 6, dy: 2); c.line("M24 66L56 71M26 74L50 78", Self.red, 2.4)

        case .jiaozi:
            plate()
            for (x, y, k) in [(48, 48, 0.95), (28, 60, 1), (68, 60, 1), (48, 70, 1.08)] as [(CGFloat, CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k)
                b.solid("M-22 5Q-20 -12 0 -14Q20 -12 22 5Q12 10 0 10Q-12 10 -22 5Z", 0xfffaf0, 0xdfd2b8, dx: 5, dy: 3); b.line("M-20 2Q-15 -9 0 -10Q15 -9 20 2", 0xeadfc8, 2)
                for (p, q) in [(-14, -7), (-7, -11), (0, -12), (7, -11), (14, -7)] as [(CGFloat, CGFloat)] { b.line("M\(p) \(q)L\(p * 0.8) \(q + 6)", 0xcdbf9f, 1.8) }
            }
            c.oval(78, 36, 14, 5.5, chinaShade); c.oval(78, 34, 14, 5.5, china); c.oval(78, 34, 10.5, 3.6, 0x4a2413); c.dot(76, 33.5, 1.4, Self.red); steam(28, 46, y: 34)

        case .lychee:
            c.line("M50 26Q48 14 40 6M50 26Q58 16 64 14M50 26Q42 24 32 30", Self.bark, 3.4)
            solid("M42 8Q58 -4 76 8Q62 18 42 8Z", Self.leaf, Self.leafShade, dx: 3, dy: 3); solid("M38 10Q22 6 10 18Q26 24 38 10Z", Self.leaf, Self.leafShade, dx: 3, dy: 3)
            for (x, y) in [(28, 44), (68, 36), (50, 52)] as [(CGFloat, CGFloat)] {
                ball(x, y, 17, 0xe2384b, 0xa91f37)
                for (p, q) in [(-7, -7), (1, -10), (8, -5), (-11, 2), (-3, -1), (5, 3), (-6, 8), (2, 11), (11, 4)] as [(CGFloat, CGFloat)] { c.dot(x + p, y + q, 1.7, 0xff7f83) }
            }
            // One is half peeled.
            ball(28, 70, 17, 0xfdfbf6, 0xd9dcdc); c.oval(23, 64, 4, 3, 0xffffff); c.shape("M11 70L17 66L22 72L28 67L34 73L40 67L45 70Q44 88 28 88Q12 87 11 70Z", 0xc92d42)
            solid("M56 76Q58 64 70 64Q84 66 84 76Q82 88 70 88Q58 88 56 76Z", 0xe2384b, 0xa91f37); for (p, q) in [(64, 71), (71, 69), (77, 74), (67, 79), (74, 81)] as [(CGFloat, CGFloat)] { c.dot(p, q, 1.7, 0xff7f83) }

        case .jinhuaHam:
            c.box(6, 80, 84, 8, 3, 0xb07a45); c.box(6, 80, 84, 4, 2, 0xd19c62)
            solid("M22 20Q40 12 60 26Q88 40 86 62Q80 80 58 80Q32 80 26 56Q24 38 14 30Q14 22 22 20Z", 0xb9502b, 0x853113, dx: 6, dy: 4); c.line("M20 28L8 14", 0xd9bd8b, 9); c.line("M9 10L4 15M12 9L8 6", 0xb8945d, 4)
            c.oval(64, 60, 19, 16, 0xf8dcae); c.oval(64, 60, 15, 12.5, 0xd9533f); c.oval(66, 61, 5, 4, 0xfdf3df); c.line("M53 56Q58 50 65 51M72 70Q76 66 77 61", 0xf4a894, 2.2); c.line("M34 32Q48 32 56 38", 0xe08a5c, 3); c.line("M12 20Q20 14 22 4", Self.red, 3)

        case .tieguanyin:
            solid("M10 52Q10 44 18 44H78Q86 44 86 52V66Q86 88 48 88Q10 88 10 66Z", 0x9c4f34, 0x6e301c, dx: 11, dy: 2)
            c.oval(48, 48, 37, 9, 0x6e301c); c.oval(48, 47, 32, 7, 0x3a5a2a)
            for (x, y) in [(28, 46), (38, 43), (48, 46), (58, 43), (68, 46), (34, 49), (44, 50), (56, 49), (63, 50)] as [(CGFloat, CGFloat)] { ball(x, y, 4.6, 0x5d8a3c, 0x3c6127); c.line("M\(x - 2) \(y)Q\(x) \(y - 3) \(x + 2) \(y - 1)", 0x9cc06c, 1.2) }
            c.shape("M36 60H60V78H36Z", 0xf7e6bd); c.shape("M40 72Q42 63 56 63Q55 75 40 72Z", Self.leafShade); c.line("M38 75L50 67", Self.leaf, 1.8)
            solid("M48 34Q34 24 38 8Q52 14 48 34Z", Self.leaf, Self.leafShade, dx: 3); solid("M49 34Q50 18 66 14Q68 30 49 34Z", 0x86cc54, Self.leafShade, dx: 3); c.line("M48 40V26", Self.leafShade, 2.4)

        case .vinegar:
            solid("M30 24H66V32Q86 38 86 58Q86 84 66 88H30Q10 84 10 58Q10 38 30 32Z", 0x5a3726, 0x3a2116, dx: 10, dy: 1); c.box(26, 18, 44, 9, 3, 0x3a2116); c.box(26, 18, 44, 5, 2.5, 0x7a4c34); solid("M30 18Q34 4 48 4Q62 4 66 18Z", Self.red, Self.redShade); c.line("M32 20H64", Self.gold, 2.4)
            c.about(48, 60, turn: 45).box(33, 45, 30, 30, 2, Self.red); Flat.blossom(c, 48, 60, 11, Self.gold, heart: Self.red); c.line("M20 50Q22 42 32 38", 0x9a6a4c, 3)
            c.oval(83, 84, 12, 4, chinaShade); c.oval(83, 82, 12, 4, china); c.oval(83, 82, 9, 2.6, 0x2c130a)

        case .knifeNoodles:
            solid("M6 62H72Q70 82 58 86H20Q8 82 6 62Z", 0x59646e, 0x3d464e, dx: 8, dy: 0); c.oval(39, 62, 33, 9, 0x3d464e); c.oval(39, 61, 29, 7, 0xe8f1ee); c.line("M16 62Q26 57 36 62M34 65Q46 59 58 63", 0xfff6da, 3.6)
            // The block of dough, the curved blade and what it sends into the pot.
            c.about(72, 24, turn: -28).box(54, 14, 38, 19, 7, 0xd8c08a); c.about(72, 24, turn: -28).box(54, 14, 36, 15, 7, 0xfff3d4)
            c.about(46, 22, turn: 24).box(32, 16, 24, 12, 2, 0xb9c6cd); c.about(46, 22, turn: 24).line("M32 28H56", 0xf3f8fa, 2.4)
            for (x, y, t) in [(44, 40, 30), (32, 46, 10), (54, 48, 60), (26, 34, 0), (40, 53, 80)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.shape("M\(x - 9) \(y)Q\(x) \(y - 5) \(x + 9) \(y)Q\(x) \(y + 3) \(x - 9) \(y)Z", 0xffedc0); b.line("M\(x - 6) \(y)H\(x + 6)", noodleShade, 1) }
            c.line("M10 54Q6 48 10 42M68 56Q64 50 68 44", 0xc8d6dc, 3); c.shape("M18 86L24 78L30 84L38 76L46 84L52 78L60 88H18Z", 0xff8a2b)

        case .paomo:
            bowl(0xf2ead8, 0xcdbf9f, band: 0x4c78b8, 0xe7c58f)
            for (x, y) in [(22, 48), (34, 44), (46, 41), (60, 44), (74, 48), (28, 54), (42, 52), (56, 54), (68, 55)] as [(CGFloat, CGFloat)] { c.box(x - 5, y - 4, 10, 8, 2.5, 0xd1aa67); c.box(x - 5, y - 4, 8.5, 6.2, 2.5, 0xfbe8bd) }
            solid("M36 38Q48 28 64 34Q66 42 54 46Q40 46 36 38Z", 0xb4684a, 0x84412a, dx: 3); c.line("M42 38Q50 33 58 37", 0xe0a083, 2); scallions([(30, 42), (52, 48), (68, 42), (38, 57)]); c.line("M66 50Q72 46 78 50", Self.leaf, 3)
            ball(80, 24, 14, 0xf0c47c, 0xc58f3e); c.line("M72 22Q80 14 88 22M75 29Q81 25 86 29", 0xb87b2e, 2); steam(26, 46, y: 28)

        case .goji:
            solid("M30 60H88Q88 82 74 88H44Q30 82 30 60Z", china, chinaShade, dx: 7, dy: 0); c.oval(59, 60, 29, 7, chinaShade); c.oval(59, 59, 29, 7, china); c.line("M34 70Q59 82 84 70", blue, 2.4)
            for (x, y, t) in [(42, 55, 20), (52, 51, -30), (62, 50, 10), (72, 53, 40), (47, 60, -10), (58, 58, 30), (69, 60, -20), (79, 58, 15), (57, 45, -15), (67, 45, 25)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.oval(x, y, 6, 3.7, 0xc22f1c); b.oval(x - 0.8, y - 0.8, 4.8, 2.6, 0xf2553a) }
            c.line("M8 88Q10 44 40 8", Self.bark, 3); for (x, y, t) in [(14, 52, -60), (24, 30, -40), (34, 16, 10), (10, 70, 20)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.shape("M\(x) \(y)Q\(x + 10) \(y - 7) \(x + 20) \(y)Q\(x + 10) \(y + 5) \(x) \(y)Z", Self.leaf) }
            for (x, y) in [(20, 48), (28, 36), (15, 64), (38, 26)] as [(CGFloat, CGFloat)] { c.line("M\(x - 3) \(y - 8)L\(x) \(y)", Self.leafShade, 1.6); c.oval(x, y + 5, 3.8, 6, 0xc22f1c); c.oval(x - 0.8, y + 4, 2.7, 4.6, 0xf2553a) }
        default: break
        }
    }
}
