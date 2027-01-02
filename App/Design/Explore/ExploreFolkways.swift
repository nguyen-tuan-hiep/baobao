import SwiftUI

/// Explore's customs, crafts and animals: the last set.
extension ExploreArt {
    func drawFolkways(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let ink: UInt32 = 0x33302f, skin: UInt32 = 0xffd9b8, skinShade: UInt32 = 0xedb78f, hair: UInt32 = 0x33272a, water: UInt32 = 0x4fb3dc, waterShade: UInt32 = 0x2f8fbd, foam: UInt32 = 0xc6ebfa
        func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 2.4) { c.dot(x, y, r, ink); c.dot(x + r * 0.35, y - r * 0.35, r * 0.35, 0xffffff) }
        func face(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            ball(x, y, r, skin, skinShade); c.dot(x - r * 0.38, y, r * 0.11, ink); c.dot(x + r * 0.38, y, r * 0.11, ink); c.dot(x - r * 0.6, y + r * 0.35, r * 0.19, 0xffa593); c.dot(x + r * 0.6, y + r * 0.35, r * 0.19, 0xffa593)
            c.line("M\(x - r * 0.22) \(y + r * 0.42)Q\(x) \(y + r * 0.62) \(x + r * 0.22) \(y + r * 0.42)", 0xc8402f, max(1.2, r * 0.11))
        }

        switch self {
        case .calligraphy:
            solid("M10 14H74V84H10Z", 0xfffaf0, 0xe3d8c3, dx: 4, dy: 3); c.box(6, 9, 72, 7, 3, 0x8a4b2c); c.box(6, 9, 72, 4, 2, 0xb0683f); c.box(6, 82, 72, 6, 3, 0x8a4b2c)
            // 永, whose strokes are every stroke.
            c.shape("M37 22L45 26Q46 30 42 31Q38 28 37 22Z", ink); c.line("M31 36H42V66Q42 71 35 67", ink, 5.4); c.line("M20 46H32Q30 58 18 66", ink, 4.6); c.line("M60 38Q54 45 46 48", ink, 4.6); c.shape("M43 46Q52 62 68 66L64 72Q50 68 41 54Z", ink)
            c.box(60, 74, 9, 8, 1, Self.red); c.line("M62.500 76.500V79.500M66.500 76.500V79.500M62.500 78H66.500", 0xffe9dc, 1)
            let b = c.about(80, 44, turn: 20); b.box(77, 8, 6, 44, 2, 0xa9743f); b.box(77, 8, 3.6, 44, 2, 0xd29c5e); b.box(76, 48, 8, 6, 1, 0x3a5d8f); b.solid("M76 54H84Q86 64 80 74Q74 64 76 54Z", 0x4b4543, 0x282423, dx: 2); b.dot(80, 7, 2.4, Self.red)

        case .xiangqi:
            solid("M4 30L18 12H78L92 30V74H4Z", 0xe9bf7a, 0xc08f45, dx: 0, dy: 4); c.shape("M8 30L20 15H76L88 30V70H8Z", 0xf6d99c)
            c.line("M8 30H88M8 42H88M8 58H88M8 70H88M20 15L8 30M8 30V42M24 30V42M40 30V42M56 30V42M72 30V42M88 30V42M8 58V70M24 58V70M40 58V70M56 58V70M72 58V70M88 58V70M30 15L24 30M42 15L40 30M54 15L56 30M66 15L72 30M14 22.500H82", 0x9a6a2c, 1.3)
            c.shape("M9 43H87V57H9Z", 0xbfe3ea); c.line("M16 47Q22 44 28 47T40 47M54 53Q60 50 66 53T80 53", 0xffffff, 1.6)
            func piece(_ x: CGFloat, _ y: CGFloat, _ hex: UInt32, _ strokes: String) { c.dot(x, y + 5, 19, 0xa8743a); c.dot(x, y, 19, 0xf8e3b8); c.dot(x, y, 15.6, hex); c.dot(x, y, 14, 0xf8e3b8); let g = c.about(x, y); g.line(strokes, hex, 2.6) }
            piece(30, 62, 0xc8321f, "M22.500 57V64M26.500 54V62Q26 67 22.500 70M30.500 58V67M30.500 58H38V66L36 67M34.300 53.500V71")
            piece(66, 38, 0x2b2b30, "M57.500 36H74.500M66 29.500V46.500M59.500 46.500H72.500")

        case .hanfu:
            solid("M36 50L24 86Q48 92 72 86L60 50Z", 0xf3a6b4, 0xd67589, dx: 6, dy: 0); c.line("M42 56L36 86M48 56V88M54 56L60 86", 0xe48a9d, 1.8); c.line("M27 80Q48 86 69 80", 0xffe3a1, 2)
            for s in [-1, 1] as [CGFloat] { let g = c.about(48, 50, sx: s); g.solid("M44 34Q58 30 64 38L84 56Q84 74 70 78Q66 66 54 52Z", 0x6fbfb4, 0x459489, dx: 4, dy: 2); g.line("M84 56Q84 73 70 77.500", 0xfff6dd, 3) }
            solid("M36 34Q48 29 60 34L58 54H38Z", 0x6fbfb4, 0x459489, dx: 4); c.line("M40 33L49 46L58 33", 0xfff6dd, 3.4); c.box(37, 46, 22, 7, 1.5, Self.red); c.line("M48 53V74M52 53Q54 62 52 70", Self.red, 2.4); c.oval(48, 64, 3, 3.4, 0x9be0b8)
            c.dot(48, 7, 7, hair); c.dot(37, 10, 4.6, hair); c.dot(59, 10, 4.6, hair); c.dot(48, 20, 13.4, hair); face(48, 22, 11); c.shape("M36.500 20Q40 10 48 11Q56 10 59.500 20Q52 18 48 14Q44 18 36.500 20Z", hair); Flat.blossom(c, 38, 9, 4.4, 0xff8fa3); c.line("M58 8L67 4M62 7V13", Self.gold, 1.8); c.dot(48, 15.6, 1.1, Self.red)

        case .gongfuTea:
            solid("M4 66H92L88 82H8Z", 0xa06a3c, 0x724624, dx: 0, dy: 4); c.oval(48, 66, 44, 8, 0xc08950); for x in stride(from: 16, through: 80, by: 8) as StrideThrough<CGFloat> { c.line("M\(x) 64V68", 0x724624, 1.8) }
            let p = c.about(56, 34, turn: -24); p.line("M73 26Q88 24 84 38Q80 46 72 44", 0x8a3f28, 4.6); p.solid("M38 30Q56 22 74 30Q80 46 66 52H46Q32 46 38 30Z", 0xb9583a, 0x8a3f28, dx: 5, dy: 2); p.solid("M40 38Q30 36 26 26L31 24Q36 32 44 32Z", 0xb9583a, 0x8a3f28, dx: 1); p.oval(56, 27.5, 14, 3.6, 0x8a3f28); p.oval(56, 26, 13, 3.6, 0xcf7150); p.dot(56, 21, 3.4, 0xb9583a); p.line("M44 34Q42 40 46 46", 0xe39472, 2.4)
            c.line("M24 43Q20 50 20 60", 0xc9772a, 3)
            for x in [20, 44, 68] as [CGFloat] { solid("M\(x - 9) 58H\(x + 9)Q\(x + 7) 70 \(x + 4) 71H\(x - 4)Q\(x - 7) 70 \(x - 9) 58Z", 0xffffff, 0xccd6dc, dx: 3, dy: 0); c.oval(x, 58, 9, 3, 0xe4ebef); c.oval(x, 58.3, 7, 2, 0xc9772a); c.line("M\(x - 6) 64Q\(x) 67 \(x + 6) 64", 0x2f62b5, 1.3) }

        case .siheyuan:
            let tile: UInt32 = 0x737d88, tileShade: UInt32 = 0x525b66, brick: UInt32 = 0xb4bac0, brickShade: UInt32 = 0x8c949c
            c.shape("M6 84L16 40H80L90 84Z", 0xe0d8c6)
            solid("M22 30H74V46H22Z", brick, brickShade, dx: 4, dy: 0); for x in [27, 38, 50, 61] as [CGFloat] { c.box(x, 33, 8, 11, 0.6, Self.red); c.line("M\(x + 4) 33V44", 0xffd9a0, 1) }; solid("M14 31L26 12H70L82 31Z", tile, tileShade, dx: 0, dy: 3)
            for x in stride(from: 24, through: 72, by: 6) as StrideThrough<CGFloat> { c.line("M\(48 + (x - 48) * 0.84) 15L\(48 + (x - 48) * 1.15) 27", tileShade, 1.2) }; c.box(24, 10, 48, 3.4, 1.5, tileShade)
            for s in [-1, 1] as [CGFloat] { let g = c.about(48, 50, sx: s); g.shape("M66 46L72 70V78L64 52Z", 0xad3228); g.solid("M68 40L82 38L95 72L74 76Z", tile, tileShade, dx: 3, dy: 2); g.line("M73 42L82 72M78 41L88 71", tileShade, 1.2) }
            c.line("M48 66V54", Self.bark, 3); ball(48, 48, 8.5, Self.leaf, Self.leafShade); ball(41, 53, 5.5, Self.leaf, Self.leafShade); ball(55, 53, 5.5, Self.leaf, Self.leafShade); for (x, y) in [(45, 46), (51, 50), (40, 53), (56, 53), (49, 43)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.5, 0xff8a2e) }
            solid("M4 72H92V88H4Z", brick, brickShade, dx: 3, dy: 0); c.box(2, 69, 92, 4.4, 1, tile); c.line("M8 78H30M10 83H30M66 78H88M66 83H86", brickShade, 1.2); solid("M30 69L36 60H60L66 69Z", tile, tileShade, dx: 0, dy: 2); c.box(37, 69, 22, 19, 0.6, Self.redShade); c.box(39, 71, 18, 17, 0.6, Self.red); c.line("M48 71V88", Self.redShade, 1.2); c.dot(45.4, 79, 1.1, Self.gold); c.dot(50.6, 79, 1.1, Self.gold)

        case .yaodong:
            solid("M0 86V42Q10 16 34 18Q52 8 70 18Q92 20 96 44V86Z", 0xe6b873, 0xbf8b45, dx: 5, dy: 0); c.line("M10 36Q22 28 34 32M56 26Q72 24 84 34", 0xbf8b45, 2); c.shape("M6 32Q14 16 34 17Q52 7 70 17Q84 18 91 30Q78 22 66 24Q50 16 36 25Q18 22 6 32Z", 0x8fbb52)
            for x in [20, 48, 76] as [CGFloat] {
                c.shape("M\(x - 12.5) 86V58Q\(x - 12.5) 42 \(x) 42Q\(x + 12.5) 42 \(x + 12.5) 58V86Z", 0xf4d9a6); c.shape("M\(x - 10) 86V58Q\(x - 10) 45 \(x) 45Q\(x + 10) 45 \(x + 10) 58V86Z", 0x7a4a2c); c.shape("M\(x - 8) 60Q\(x - 8) 47 \(x) 47Q\(x + 8) 47 \(x + 8) 60Z", 0xfff3d2)
                c.line("M\(x) 47V60M\(x - 8) 54H\(x + 8)M\(x - 4) 49V60M\(x + 4) 49V60", 0x7a4a2c, 1.2); c.box(x - 7, 63, 7, 23, 0.6, 0x4f7f95); c.box(x + 1.4, 63, 6, 11, 0.6, 0xfff3d2); c.about(x + 4.4, 68.5, turn: 45).box(x + 2.4, 66.5, 4, 4, 0.5, Self.red)
            }
            for (x, k) in [(34, 0), (62, 1)] as [(CGFloat, Int)] { c.line("M\(x) 54V74", k == 0 ? 0xf2b632 : Self.red, 4.6); c.line("M\(x - 1.6) 57L\(x + 1.6) 60M\(x - 1.6) 63L\(x + 1.6) 66M\(x - 1.6) 69L\(x + 1.6) 72", k == 0 ? 0xc98a1b : Self.redShade, 1.2) }
            solid("M0 88V84H96V88Z", 0xd3a562, 0xae7d3c, dx: 0, dy: 2)

        case .waistDrum:
            solid("M4 88Q2 78 14 78Q20 70 32 76Q42 72 50 79Q60 72 70 77Q82 70 86 79Q96 80 92 88Z", 0xf0d7a8, 0xdcb97c, dx: 2, dy: 3)
            c.line("M42 58L26 66L24 78M54 58L70 62L80 54", 0xfff6e6, 8.5); c.line("M24 79L18 80M80 54L85 49", ink, 5); c.line("M38 36L20 28L14 14M58 36L76 30L82 16", 0xfff6e6, 7.5)
            c.dot(14, 13, 3.6, skin); c.dot(82, 15, 3.6, skin); c.line("M14 13L24 6M82 15L72 8", Self.bark, 2.4); c.line("M14 13Q4 18 6 30Q10 36 4 42M82 15Q93 20 90 32Q86 38 92 44", Self.red, 3)
            solid("M36 34Q48 29 60 34L58 60H38Z", 0xfff6e6, 0xdccdb2, dx: 4); c.shape("M36 34L44 31L45 56H38ZM60 34L52 31L51 56H58Z", 0x3b4250); c.line("M40 32L60 52", Self.red, 2.4)
            c.about(48, 54, turn: 8).solid("M32 48Q48 43 64 48V61Q48 66 32 61Z", Self.red, Self.redShade, dx: 3, dy: 3); let g = c.about(48, 54, turn: 8); g.oval(32, 54.5, 3.6, 6.8, 0xfbeecb); g.oval(64, 54.5, 3.6, 6.8, 0xe0cb9c); g.line("M40 46.500V62.500M56 46.500V62.500", Self.gold, 2)
            face(48, 20, 11); c.shape("M36.500 18Q36 7 48 7Q60 7 59.500 18Q48 12 36.500 18Z", 0xffffff); c.line("M37 17Q48 11 59 17", 0xd3dde4, 1.8); c.shape("M52 9L60 1L62 7L68 6L58 13Z", 0xffffff)

        case .moltenIron:
            solid("M2 84V40Q2 6 48 6Q94 6 94 40V84Q48 92 2 84Z", 0x2c3658, 0x1c2340, dx: 3, dy: 3)
            for i in 0..<11 { let a = (-172 + Double(i) * 16.4) * .pi / 180, l: CGFloat = i % 2 == 0 ? 36 : 29, x = 50 + cos(a) * l, y = 44 + sin(a) * l * 0.92; c.line("M50 44Q\(50 + cos(a) * l * 0.6) \(44 + sin(a) * l * 0.8) \(x) \(y + 6)", i % 3 == 0 ? 0xffe28a : i % 3 == 1 ? 0xff9a2e : 0xffbf3f, i % 2 == 0 ? 2.6 : 2) }
            for i in 0..<30 { let a = Double(i) * 2.4, r = 10 + CGFloat((i * 13) % 30), x = 50 + cos(a) * r * 1.15, y = 36 + sin(a) * r * 0.8; if y > 9 && y < 74 && x > 7 && x < 90 { c.dot(x, y, i % 4 == 0 ? 1.9 : 1.2, i % 3 == 0 ? 0xfff3c4 : 0xffb338) } }
            c.dot(50, 44, 6, 0xffd05a); c.dot(50, 44, 3.4, 0xfffbe6)
            c.shape("M6 84Q48 74 90 84Q48 91 6 84Z", 0x59435a); c.line("M30 72L24 84M34 72L40 84", 0x9c6b4a, 5); solid("M24 54Q32 50 39 55L37 74H26Z", 0xd98d57, 0xa8633a, dx: 4); c.line("M36 57L46 50", 0xd98d57, 4.4); c.line("M44 54L51 45", 0xe8c08a, 2.6); c.line("M26 57L20 66", 0xd98d57, 4.4); c.dot(31, 46, 6, 0xe5a273); c.shape("M21 45L31 36L41 45Q31 48 21 45Z", 0xe9c26a)
            solid("M70 68H86L84 83H72Z", 0x6e6a74, 0x4a4652, dx: 3, dy: 0); c.oval(78, 68, 8, 2.6, 0xffb338); c.oval(78, 67.6, 5, 1.5, 0xfff3c4)

        case .zanhua:
            solid("M14 88Q16 68 40 65H56Q80 68 82 88Z", 0xf17f9c, 0xcf5577, dx: 6, dy: 1); c.line("M42 66L48 75L60 78", 0x8c2f52, 2.4); c.box(42, 58, 12, 11, 4, skinShade)
            c.oval(48, 26, 32, 22, hair)
            for (x, y, r, k) in [(18, 30, 8, 0), (22, 18, 8, 1), (34, 9, 8, 2), (48, 6, 8, 3), (62, 9, 8, 0), (74, 18, 8, 4), (78, 30, 8, 1)] as [(CGFloat, CGFloat, CGFloat, Int)] { Flat.blossom(c, x, y, r, [0xff6f91, 0xffffff, 0xffb13d, 0xf2476a, 0xb58bea][k]) }
            for (x, y, r, k) in [(28, 27, 6, 3), (36, 19, 6, 4), (48, 17, 6.4, 1), (60, 19, 6, 2), (68, 27, 6, 3)] as [(CGFloat, CGFloat, CGFloat, Int)] { Flat.blossom(c, x, y, r, [0xff6f91, 0xffffff, 0xffb13d, 0xf2476a, 0xb58bea][k]) }
            for (x, y) in [(27, 11), (69, 12), (14, 38), (82, 38), (55, 11)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, Self.leaf) }
            face(48, 46, 19); c.shape("M29 46Q28 27 48 27Q68 27 67 46Q62 36 48 33Q34 36 29 46Z", hair); c.line("M6 24L16 26M90 24L80 26", 0xfff6dd, 3); c.line("M29 52V58M67 52V58", Self.gold, 2.4); c.dot(29, 59, 2.2, Self.red); c.dot(67, 59, 2.2, Self.red)

        case .sugarPainting:
            solid("M4 66L16 46H80L92 66V76H4Z", 0xe7ecee, 0xb4c0c6, dx: 0, dy: 8); c.line("M22 52L34 62M62 50L76 62", 0xcfd9dd, 1.6)
            c.line("M46 60L50 90", 0xa9743f, 4.4); c.line("M45.500 60L49.500 90", 0xdcae74, 2.4)
            // A phoenix of poured sugar.
            let syrup = "M44 54Q28 54 26 40Q26 28 34 24Q30 14 38 10Q48 8 48 18Q46 26 54 32Q66 40 60 50Q54 56 44 54ZM54 34Q62 20 76 22Q84 26 78 32Q72 34 72 29M60 40Q74 32 86 40Q90 48 82 50Q76 48 79 44M59 48Q70 48 78 58Q78 66 70 64Q66 60 70 57M34 38Q38 30 46 36Q50 44 42 48Q34 46 34 38ZM38 10Q34 2 28 6M42 9Q42 0 48 2M34 16L24 18L34 22"
            c.line(syrup, 0xa95312, 5.4); c.line(syrup, 0xe9962a, 3.6); c.line("M28 36Q28 29 34 26M58 30Q64 23 74 24M64 40Q74 35 84 41", 0xffdb8a, 1.4); c.dot(41, 15, 1.8, 0xa95312)
            c.line("M70 70L92 30", 0x8c6a3a, 3.4); c.oval(70, 72, 9, 5.4, 0xb8802f); c.oval(70, 70.6, 9, 4.6, 0xe2b65a); c.oval(70, 70.6, 6.4, 3, 0xd9761a)

        case .rabbitGod:
            // The tiger.
            c.line("M78 66Q94 62 90 46", 0xd97d1d, 6); c.line("M90 52L86 50M91 58L87 57", ink, 2.4)
            solid("M10 86V66Q12 54 30 54H66Q84 54 84 70V86H70V78H32V86Z", 0xffae3d, 0xd97d1d, dx: 4, dy: 2); c.line("M66 58V68M73 59V69M79 62V70", ink, 2.6); ball(24, 62, 16, 0xffae3d, 0xd97d1d); ball(12, 49, 4.6, 0xffae3d, 0xd97d1d); ball(36, 49, 4.6, 0xffae3d, 0xd97d1d)
            c.oval(24, 69, 9, 6.4, 0xfff3dd); c.shape("M21 65H27L24 68Z", 0xc8402f); c.line("M24 68V71M20 72Q24 75 28 72", ink, 1.5); eye(17, 60, 2.2); eye(31, 60, 2.2); c.line("M20 50H28M22 53.500H26M24 48V57", ink, 1.8)
            // The rabbit, in armour.
            c.line("M70 50V14", 0x8a5a35, 2); c.shape("M70 14L88 20L70 30Z", Self.red); c.line("M70 15L86 20L70 28", Self.gold, 1.4)
            solid("M36 68Q34 44 52 42Q70 44 70 68Q52 74 36 68Z", Self.red, Self.redShade, dx: 4); solid("M42 44Q52 40 63 44L62 58Q52 62 43 58Z", Self.gold, Self.goldShade, dx: 3); c.line("M46 49H59M46 54H59M49 46V58M56 46V58", Self.goldShade, 1.2); c.line("M37 62Q52 70 69 62", 0x3fa089, 3.4)
            c.line("M58 52L64 46", 0xffffff, 5); c.line("M62 32L66 60", 0x9a6a35, 3)
            for (x, t) in [(45, -8), (57, 8)] as [(CGFloat, Double)] { let g = c.about(x, 20, turn: t); g.oval(x, 9, 4.6, 12, 0xd9dfe4); g.oval(x - 0.6, 9, 4, 11.4, 0xffffff); g.oval(x - 0.4, 10, 1.9, 8, 0xffb3b8) }
            ball(51, 31, 12.5, 0xffffff, 0xd9dfe4); c.shape("M39 27Q40 18 51 17Q62 18 63 27Q51 21 39 27Z", Self.gold); c.dot(51, 20, 2.2, Self.red); c.dot(46, 31, 1.7, ink); c.dot(56, 31, 1.7, ink); c.dot(43, 35, 2.2, 0xffa593); c.dot(59, 35, 2.2, 0xffa593); c.line("M49 35L51 36.500L53 35M51 36.500V39", 0xc8402f, 1.5)

        case .lusheng:
            let reed: UInt32 = 0xe3c06a, reedShade: UInt32 = 0xb48d38
            c.oval(50, 86, 30, 2.8, 0xc9c2b2)
            for (x, t, t2) in [(44, 4, 78), (52, 12, 80), (60, 20, 80), (68, 28, 78)] as [(CGFloat, CGFloat, CGFloat)] { c.line("M\(x) \(t2)V\(t)", reedShade, 6); c.line("M\(x - 0.8) \(t2)V\(t)", reed, 4); for y in stride(from: t + 10, to: 54, by: 14) as StrideTo<CGFloat> { c.line("M\(x - 2.6) \(y)H\(x + 2.6)", reedShade, 1.5) }; c.oval(x, t - 2, 2.2, 1.2, 0x6b4f1e) }
            c.box(41, 1, 7, 15, 3, 0x6e4a2b); c.box(41, 1, 4.6, 15, 3, 0x94683f)
            c.about(56, 64, turn: -14).solid("M2 64Q20 58 36 58Q44 52 58 53Q74 54 76 64Q74 74 58 75Q44 76 36 70Q20 69 2 66Z", 0xa55f35, 0x733c1e, dx: 3, dy: 4)
            let g = c.about(56, 64, turn: -14); g.line("M42 56V73M50 53.500V75M62 53.500V75M70 56V72", Self.gold, 2); g.line("M20 62V67M28 61V68", Self.gold, 1.8)
            c.line("M40 42H72M40 47H72", Self.red, 3); c.line("M72 45Q84 48 80 60Q76 68 84 76M72 45Q80 54 74 62Q70 70 76 78", Self.red, 2.6); c.dot(84, 77, 2.8, Self.gold); c.dot(76, 79, 2.8, Self.gold)

        case .peacockDance:
            // The skirt, spread like a tail.
            solid("M40 50Q66 48 92 30Q100 62 84 86H20Q28 66 40 50Z", 0x2fae8c, 0x1d7f68, dx: 4, dy: 3); c.line("M44 52Q66 60 76 86M46 50Q76 54 88 74M42 54Q52 68 54 86M50 48Q78 46 93 50", 0x8fe0c0, 1.6)
            for (x, y) in [(88, 42), (90, 58), (82, 74), (66, 80), (48, 79), (74, 58), (62, 66), (32, 80)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4.6, 5.2, Self.gold); c.oval(x, y, 3.2, 3.8, 0x2a7fd1); c.oval(x, y + 0.4, 1.6, 2, 0x1b2f63) }
            solid("M34 34Q42 29 49 34L50 54Q42 58 35 54Z", 0x2a9fc4, 0x1b7396, dx: 3); c.line("M36 52H50", Self.gold, 2.6)
            // One hand up as a peacock's head, one behind.
            c.line("M37 37L22 32L20 14", skinShade, 6); c.line("M36.500 36.500L21.500 31.500L19.500 14", skin, 4.4); c.line("M19.500 13L12 10M19.500 12L17 3M19.500 12L22 3.500M19.500 12L26 6", skin, 2.2); c.line("M48 36L62 32L72 20", skinShade, 6); c.line("M47.500 35.500L61.500 31.500L71.500 19.500", skin, 4.4); c.line("M71.500 19L79 17M71.500 18L77 11M71.500 18L72 9", skin, 2.2)
            c.dot(21, 24, 2.4, Self.gold); c.dot(67, 25.5, 2.4, Self.gold); c.dot(43, 8, 6, hair); c.dot(42, 19, 11.4, hair); face(40.5, 20.5, 9.6); c.shape("M30.500 19Q32 10 42 10Q50 11 51 20Q44 18 40 14Q36 18 30.500 19Z", hair); Flat.blossom(c, 49, 12, 4.2, 0xff8fa3); c.line("M43 3L40 -1M45 3L48 -1", 0x2fae8c, 1.8)

        case .brownPheasant:
            solid("M0 88Q24 78 48 82Q74 78 96 88Z", 0x9ccb5d, 0x78a843, dx: 3, dy: 2)
            solid("M56 50Q74 30 92 34Q98 44 88 52Q96 58 88 68Q76 74 60 66Z", 0xf4f1ea, 0xcfc8ba, dx: 3, dy: 3); c.line("M88 36Q98 44 90 54M88 54Q96 62 86 68", 0x4a3b45, 4.6); c.line("M66 52Q76 42 86 42M68 60Q78 56 86 58", 0xcfc8ba, 1.8)
            c.line("M40 72V85M50 72V85", 0xb3372a, 3.4); c.line("M40 85L34 87M50 85L44 87", 0xb3372a, 2.6)
            solid("M18 48Q26 40 42 40Q62 38 70 52Q70 70 52 75Q32 78 22 66Q16 58 18 48Z", 0x8a5d3d, 0x5d3b25, dx: 4, dy: 4); solid("M34 50Q50 44 64 54Q58 68 44 67Q34 62 34 50Z", 0x734a2e, 0x52331f, dx: 3, dy: 2); c.line("M40 56Q50 54 58 58M42 62Q50 61 54 63", 0x9d7048, 1.6)
            solid("M18 52Q14 34 20 24Q32 18 38 28Q40 40 42 46Q30 58 18 52Z", 0x453333, 0x2c1f20, dx: 3); ball(26, 21, 11, 0x453333, 0x2c1f20); c.oval(22, 21, 7, 6, 0xe23a2c); eye(21.5, 20, 2); c.shape("M15 18L3 23L15 26Z", 0xe8c9a0)
            c.line("M22 30Q32 30 44 14", 0xd3dde4, 5); c.line("M21 29Q32 29 43 13.500", 0xffffff, 3.8)

        case .whiteLippedDeer:
            solid("M0 50L20 26L34 42L52 20L74 44L84 34L96 50V60H0Z", 0xa9c0d0, 0x7f9db2, dx: 4, dy: 0); c.shape("M20 26L27 34L21 36L14 33ZM52 20L62 31L54 33L45 29Z", 0xffffff)
            solid("M0 88V60Q48 50 96 60V88Z", 0xc9c77a, 0xa3a052, dx: 0, dy: 4)
            let coat: UInt32 = 0x9a6d48, coatShade: UInt32 = 0x6d4a2f
            c.line("M34 64V84M62 64V84", coatShade, 5.6); c.line("M27 62V86M56 62V86", coat, 5.6); c.line("M27 84V86M56 84V86M34 82V84M62 82V84", ink, 5.4); ball(17, 52, 5.4, 0xf3e3c6, 0xd8c19a)
            solid("M16 52Q20 42 40 43Q58 42 66 46L64 64Q44 70 24 66Q14 62 16 52Z", coat, coatShade, dx: 4, dy: 4); c.shape("M24 63Q42 69 60 64Q44 62 24 63Z", 0xf3e3c6)
            c.line("M69 20Q60 12 62 2M65 13Q56 12 52 4M62 8Q57 6 56 2M75 20Q84 14 84 1M80 13Q90 12 93 4", 0xcbb391, 3.4)
            solid("M54 56Q58 42 64 32Q62 20 72 18Q82 18 88 28Q94 32 92 37Q86 40 78 38Q72 52 66 62Z", coat, coatShade, dx: 3, dy: 2); c.shape("M84 26Q94 31 92.500 37Q88 40 80 38Q80 31 84 26Z", 0xffffff); c.oval(91, 32, 2.2, 1.8, ink); c.line("M82 36H90", 0xc3b6a4, 1.3); eye(77, 26, 2.1); solid("M66 22Q56 20 54 13Q64 11 69 18Z", coat, coatShade, dx: 1)

        case .chineseMerganser:
            solid("M0 66Q24 60 48 66Q72 72 96 66V86Q48 92 0 86Z", water, waterShade, dx: 0, dy: 4)
            solid("M14 58Q20 48 44 50Q70 46 92 52Q90 68 74 74Q44 80 24 72Q12 68 14 58Z", 0xffffff, 0xcfdae1, dx: 3, dy: 4)
            // Scales along the flank.
            for (k, y) in [(0, 58), (1, 63.5), (0, 69)] as [(CGFloat, CGFloat)] { for i in 0..<5 { let x = 42 + CGFloat(i) * 8.5 + k * 4; c.line("M\(x - 4) \(y - 2)Q\(x) \(y + 4) \(x + 4) \(y - 2)", 0x7d8a94, 1.5) } }
            solid("M36 50Q60 42 92 51Q84 58 66 56Q50 58 36 50Z", 0x3b4250, 0x242a35, dx: 3, dy: 2); c.line("M54 50H66M56 53H64", 0xffffff, 1.6); solid("M84 52L96 46L94 58Z", 0x8a97a1, 0x65727c, dx: 1)
            c.line("M28 58Q22 44 28 32", 0x15483d, 11); solid("M14 30Q14 16 28 15Q38 16 42 22L56 18L46 27L60 28L46 33L56 38L42 38Q36 46 26 44Q14 42 14 30Z", 0x1f6e5c, 0x124539, dx: 3, dy: 3); c.line("M20 24Q26 19 33 21", 0x4fae94, 2)
            c.line("M15 31L1 33Q-1 35 1 36", 0xb02414, 4); c.line("M15 30.500L2 32.500", 0xf0503a, 2.4); eye(22, 28, 2.1)
            c.line("M10 78H28M52 82H78", foam, 2); c.line("M4 70Q14 74 22 73M76 75Q86 73 92 71", foam, 1.6)
        default: break
        }
    }
}
