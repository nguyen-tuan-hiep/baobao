import SwiftUI

/// Explore's old places and finds: the fourth set.
extension ExploreArt {
    func drawRelics(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let stone: UInt32 = 0xd9c49a, stoneShade: UInt32 = 0xb0976a, brick: UInt32 = 0xa8a59b, brickShade: UInt32 = 0x7f7c74, roof: UInt32 = 0x55636f, roofShade: UInt32 = 0x3c4853, water: UInt32 = 0x5fb6d6, foam: UInt32 = 0xc6ebfa, dark: UInt32 = 0x4b3a2c
        let bronze: UInt32 = 0x5f9e86, bronzeShade: UInt32 = 0x3d7562, bronzeLit: UInt32 = 0x9fd0ba
        /// A roof with turned-up corners: its middle, its eaves' height, half its width and its rise.
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade)
        }
        func battlements(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ color: UInt32) { for k in stride(from: x, to: x + w - 3, by: 8) { c.box(k, y - 5, 5, 6, 0.5, color) } }

        switch self {
        case .kumbum:
            solid("M2 88Q24 70 48 78Q74 70 94 88Z", 0x9ccb5d, 0x78a843, dx: 3, dy: 3)
            for (x, k) in [(20, 0.8), (76, 0.8), (48, 1.15)] as [(CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: 86); b.scaleBy(x: k, y: k)
                b.solid("M-20 0V-8H-16V-15H-12V-20H12V-15H16V-8H20V0Z", 0xffffff, 0xd3dbe0, dx: 6, dy: 0); b.solid("M-11 -20Q-17 -40 0 -42Q17 -40 11 -20Z", 0xffffff, 0xd3dbe0, dx: 5); b.box(-5, -34, 10, 12, 2, Self.red); b.box(-3, -31, 6, 9, 1, Self.gold)
                b.solid("M-6 -42L-2.500 -64H2.500L6 -42Z", Self.gold, Self.goldShade, dx: 2, dy: 0); b.line("M-5 -47H5M-4.500 -52H4.500M-3.500 -57H3.500", Self.goldShade, 1.4); b.oval(0, -65, 7, 2.2, Self.goldShade); b.dot(0, -69, 2.8, Self.gold); b.line("M-15.500 -11H15.500", Self.red, 2)
            }

        case .yinxu:
            solid("M20 66H32V88H20ZM64 66H76V88H64Z", bronze, bronzeShade, dx: 4, dy: 0); c.line("M20 74H32M64 74H76", bronzeLit, 2)
            c.box(14, 6, 9, 22, 3, bronzeShade); c.box(73, 6, 9, 22, 3, bronzeShade); c.box(17, 11, 3, 14, 1, 0x274d40); c.box(76, 11, 3, 14, 1, 0x274d40)
            solid("M8 24H88V34H85V68H11V34H8Z", bronze, bronzeShade, dx: 7, dy: 3); c.line("M9 29H87", bronzeLit, 2.4); c.box(22, 42, 52, 18, 1, bronzeShade)
            // A beast's mask on its face.
            c.oval(38, 50, 5, 3.8, bronzeLit); c.oval(58, 50, 5, 3.8, bronzeLit); c.dot(38, 50, 1.9, 0x274d40); c.dot(58, 50, 1.9, 0x274d40); c.line("M48 43V57M43 57H53M28 55Q24 48 30 45M68 55Q72 48 66 45", bronzeLit, 2.2); c.line("M16 39H80M16 64H80", bronzeLit, 1.6)

        case .chimeBells:
            c.box(4, 6, 88, 7, 2, 0x7a2b1d); c.box(4, 6, 88, 4, 2, Self.red); c.box(4, 42, 88, 7, 2, 0x7a2b1d); c.box(4, 42, 88, 4, 2, Self.red); for x in [4, 86] as [CGFloat] { c.box(x, 5, 7, 83, 2, 0x7a2b1d); c.box(x, 5, 4.500, 83, 2, Self.red); c.box(x - 1, 5, 9, 9, 2, Self.gold); c.box(x - 1, 41, 9, 9, 2, Self.gold) }
            func bell(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k); b.line("M0 -4V4", dark, 3)
                b.solid("M-7 3H7L10 25Q0 19 -10 25Z", 0xc79a45, 0x8f6a26, dx: 4, dy: 0); b.line("M-7.500 8H7.500M-8.500 14H8.500", 0x8f6a26, 1.2); for p in [-4, 0, 4] as [CGFloat] { b.dot(p, 11, 1.3, 0xf3d58c) }
            }
            for (i, x) in [18, 29, 40, 51, 62, 73, 82].enumerated() as EnumeratedSequence<[CGFloat]> { bell(x, 15, 0.55 + CGFloat(i) * 0.03) }
            for (x, k) in [(22, 1), (45, 1.2), (71, 1.4)] as [(CGFloat, CGFloat)] { bell(x, 52, k) }

        case .flyingHorse:
            // One hoof rests on a swallow in flight.
            solid("M24 82Q36 74 52 80L70 76L62 84L72 88L50 86Q34 90 24 82Z", bronze, bronzeShade, dx: 3); c.shape("M36 80L30 70L48 79Z", bronzeShade); c.dot(29, 81.5, 1.2, 0x274d40)
            c.line("M40 48Q42 62 50 66L46 78", bronzeShade, 6); c.line("M64 48Q78 52 74 62L84 66", bronze, 6.4); c.line("M36 46Q22 52 24 60L12 64", bronze, 6.4); c.line("M60 48Q66 62 80 78", bronzeShade, 6)
            solid("M66 34Q82 22 94 30Q84 32 80 44Q72 50 66 44Z", bronze, bronzeShade, dx: 3); solid("M28 40Q40 30 58 32Q72 32 70 46Q60 56 44 52Q30 54 28 40Z", bronze, bronzeShade, dx: 5, dy: 4)
            solid("M26 46Q24 30 26 20Q16 22 8 20Q6 12 14 10L24 4L30 0L32 7Q44 16 44 36Q36 48 26 46Z", bronze, bronzeShade, dx: 5); c.line("M33 8Q46 20 46 34", 0x274d40, 3); c.dot(20, 12, 1.8, 0x274d40); c.line("M10 18H16", 0x274d40, 1.6); c.line("M34 38Q44 34 56 36", bronzeLit, 2.4)

        case .dujiangyan:
            solid("M2 46Q18 20 36 34Q54 14 72 30Q86 24 94 46V60H2Z", Self.pine, Self.pineShade, dx: 5, dy: 3); c.shape("M2 48H94V88H2Z", water); c.shape("M2 48Q10 60 2 70ZM94 48Q88 60 94 72Z", Self.leaf)
            // The river parts round a long spit.
            solid("M48 52Q58 66 66 88H30Q38 66 48 52Z", stone, stoneShade, dx: 5, dy: 0); solid("M48 60Q54 72 58 88H38Q42 72 48 60Z", Self.leaf, Self.leafShade, dx: 3, dy: 0)
            c.line("M40 54Q28 66 20 86M30 54Q18 64 10 78M56 54Q68 66 78 86M66 54Q78 64 88 78", foam, 2.4)
            c.box(33, 38, 30, 9, 1, Self.redShade); for x in [36, 43, 50, 57] as [CGFloat] { c.box(x, 38, 3, 10, 0, Self.red) }
            eaves(48, 39, 24, 10, roof, roofShade); c.box(40, 22, 16, 8, 1, Self.redShade); eaves(48, 24, 15, 10, roof, roofShade); c.dot(48, 13, 2, Self.gold); c.line("M8 47L34 45M62 45L90 47", 0xa87647, 2.6)

        case .dazu:
            solid("M4 88V26Q10 8 30 10Q48 0 68 9Q88 8 92 28V88Z", stone, stoneShade, dx: 6, dy: 3); solid("M16 88V44Q18 18 48 17Q78 18 80 44V88Z", 0x9c7f55, 0x86693f, dx: 0, dy: 4)
            c.oval(48, 36, 18, 18, Self.gold); c.oval(48, 36, 14.5, 14.5, 0x3c9c92); solid("M24 88Q24 62 38 56H58Q72 62 72 88Z", 0x3f7fb8, 0x2a5a88, dx: 6, dy: 0); c.shape("M42 56Q48 74 54 56Z", 0xf3d5ae); c.line("M34 64Q46 80 62 86M62 64Q56 74 48 78", Self.gold, 2.4)
            ball(48, 40, 12, 0xf3d5ae, 0xcfa878); c.shape("M36 38Q36 24 48 24Q60 24 60 38Q54 31 48 32Q42 31 36 38Z", 0x2f4a7c); ball(48, 24, 5, 0x2f4a7c, 0x213659); c.line("M41 41Q43.5 43 46 41M50 41Q52.5 43 55 41M45 47Q48 49 51 47", 0x8a5a35, 1.7); c.dot(48, 34, 1.4, Self.red)
            for (x, y) in [(22, 50), (74, 50)] as [(CGFloat, CGFloat)] { ball(x, y, 5, 0xf3d5ae, 0xcfa878); solid("M\(x - 6) \(y + 24)V\(y + 9)Q\(x) \(y + 3) \(x + 6) \(y + 9)V\(y + 24)Z", Self.red, Self.redShade, dx: 3) }

        case .guge:
            let earth: UInt32 = 0xdaa868, earthShade: UInt32 = 0xb37f43
            solid("M2 88Q6 66 20 60L28 40L36 34L40 18H60L64 34L72 42L78 60Q90 66 94 88Z", earth, earthShade, dx: 9, dy: 2)
            solid("M40 20V8H46V4H56V10H61V20Z", 0xedc58c, earthShade, dx: 4, dy: 0); solid("M28 42V30H40V42ZM62 44V32H72V44Z", Self.red, Self.redShade, dx: 3, dy: 0); c.box(27, 28, 14, 3, 1, 0xfdf3df); c.box(61, 30, 12, 3, 1, 0xfdf3df)
            for (x, y) in [(45, 28), (54, 32), (38, 50), (48, 48), (60, 52), (26, 64), (36, 66), (50, 64), (66, 66), (76, 72), (18, 76), (44, 78), (60, 78)] as [(CGFloat, CGFloat)] { c.shape("M\(x - 2.8) \(y + 7)V\(y + 1)Q\(x) \(y - 3) \(x + 2.8) \(y + 1)V\(y + 7)Z", 0x6b4420) }
            c.line("M12 82Q30 70 40 60Q50 54 46 42", 0xf6dcae, 2.4); c.box(48, 9, 4, 6, 1, 0x6b4420)

        case .zhouzhuang:
            c.shape("M0 66H96V88H0Z", water); c.line("M6 84H24M70 80H90M40 86H58", foam, 2)
            for (x, w, h) in [(0, 26, 34), (70, 26, 38)] as [(CGFloat, CGFloat, CGFloat)] {
                c.box(x, 70 - h, w, h, 0, 0xdcdfdc); c.box(x, 70 - h, w - 5, h, 0, 0xffffff); eaves(x + w / 2, 72 - h, w * 0.62, 11, roof, roofShade); c.box(x + 5, 80 - h, 6, 8, 1, 0x7a4426); c.box(x + 14, 80 - h, 6, 8, 1, 0x7a4426); c.box(x + 9, 58, 8, 12, 1, 0x7a4426); c.line("M\(x + w / 2 + 10) \(75 - h)V\(79 - h)", dark, 1.4); ball(x + w / 2 + 10, 82 - h, 3.4, Self.red, Self.redShade)
            }
            solid("M16 70Q30 40 48 40Q66 40 80 70H68Q64 52 48 52Q32 52 28 70Z", 0xc3c6c0, 0x93978f, dx: 3, dy: 3); c.line("M20 62Q32 37 48 37Q64 37 76 62", 0xe6e8e2, 3); c.shape("M30 70Q34 88 48 88Q62 88 66 70Z", 0x4a9fc0)
            solid("M30 76Q48 84 68 76Q64 86 56 86H42Q34 86 30 76Z", 0x9b5a34, 0x6f3c20, dx: 3); c.shape("M40 77Q41 68 49 68Q57 68 58 77Z", 0xb98a55); c.line("M64 76L70 54", 0xb07a45, 2)

        case .sunMausoleum:
            solid("M0 74Q16 30 48 22Q80 30 96 74V88H0Z", Self.pine, Self.pineShade, dx: 7, dy: 3)
            solid("M34 48H62L78 88H18Z", 0xeceae4, 0xc9c6bd, dx: 7, dy: 0); for k in 0..<7 { let y = 53 + CGFloat(k) * 5.2, w = 15.5 + CGFloat(k) * 2.1; c.line("M\(48 - w) \(y)H\(48 + w)", 0xb9b5aa, 1.3) }; c.line("M45 48L41 88M51 48L55 88", 0xb9b5aa, 1.6)
            c.box(24, 26, 48, 22, 1, 0xd3d0c8); c.box(24, 26, 43, 22, 1, 0xffffff); for x in [32, 45, 58] as [CGFloat] { c.shape("M\(x) 48V36Q\(x + 3.5) 31 \(x + 7) 36V48Z", 0x5a4a3c) }
            c.box(20, 22, 10, 26, 1, 0xffffff); c.box(66, 22, 10, 26, 1, 0xd3d0c8); eaves(48, 28, 32, 9, 0x2f7fd6, 0x1f5dab); c.box(35, 14, 26, 7, 0, 0xffffff); eaves(48, 16, 22, 11, 0x2f7fd6, 0x1f5dab); c.line("M37 5H59", 0x6bb0f0, 2)
            for x in [10, 86] as [CGFloat] { c.solid("M\(x - 7) 86L\(x) 54L\(x + 7) 86Z", 0x3aa87a, Self.pineShade, dx: 3, dy: 0) }

        case .yungang:
            solid("M2 88V30Q6 10 28 12Q50 2 72 11Q92 10 94 32V88Z", 0xd8b27c, 0xae8650, dx: 6, dy: 3)
            c.shape("M22 88V44Q24 20 54 20Q84 22 84 48V88Z", 0x8a6538); c.oval(53, 42, 21, 21, 0xb48a52)
            solid("M26 88Q26 66 40 60H66Q80 66 80 88Z", 0xe7c897, 0xb99463, dx: 7, dy: 0); c.line("M36 66Q50 78 72 74M34 74Q50 86 74 82", 0xb99463, 2)
            solid("M40 44Q40 28 53 28Q66 28 66 44Q66 58 53 60Q40 58 40 44Z", 0xe7c897, 0xb99463, dx: 4); solid("M46 30Q46 20 53 20Q60 20 60 30Z", 0xe7c897, 0xb99463, dx: 3); c.line("M43 34Q53 29 63 34M44.500 45Q47.500 47 50 45M56 45Q58.500 47 61 45M49 53Q53 56 57 53", 0x8a6538, 1.7); c.line("M39 40V52M67 40V52", 0xe7c897, 4)
            for (x, y) in [(10, 36), (10, 54), (10, 72)] as [(CGFloat, CGFloat)] { c.shape("M\(x - 5) \(y + 11)V\(y)Q\(x) \(y - 7) \(x + 5) \(y)V\(y + 11)Z", 0x8a6538); c.dot(x, y + 2, 2.3, 0xe7c897); c.oval(x, y + 8, 3.6, 3.4, 0xe7c897) }

        case .shanhaiPass:
            c.shape("M50 70Q74 64 96 70V88H40Z", water); c.line("M70 78H88M78 84H94", foam, 2); solid("M2 66Q14 40 28 52L34 88H2Z", Self.leaf, Self.leafShade)
            solid("M6 88V58H90V72H78V88Z", brick, brickShade, dx: 6, dy: 0); battlements(6, 58, 84, brick); c.line("M10 66H26M14 73H30M66 66H86M62 80H76", brickShade, 1.5); solid("M22 88V52H70V88Z", 0xbab7ac, brickShade, dx: 7, dy: 0); battlements(22, 52, 48, 0xbab7ac); c.shape("M38 88V74Q46 62 54 74V88Z", dark)
            c.box(28, 30, 36, 18, 0, Self.redShade); c.box(28, 30, 31, 18, 0, Self.red); for x in [32, 41, 50] as [CGFloat] { c.box(x, 35, 6, 8, 1, 0xffdf94) }
            eaves(46, 34, 27, 9, roof, roofShade); c.box(33, 18, 26, 9, 0, Self.redShade); c.box(36, 19, 20, 7, 1, 0xfff1d0); c.line("M39 22.500H53", dark, 2.4); eaves(46, 20, 22, 12, roof, roofShade); c.line("M35 8H57", Self.gold, 2)

        case .genghis:
            solid("M2 88Q26 78 48 82Q72 78 94 88Z", 0xb8c860, 0x94a344, dx: 3, dy: 2)
            for (x, k) in [(20, 0.72), (76, 0.72), (48, 1.05)] as [(CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: 84); b.scaleBy(x: k, y: k)
                b.solid("M-21 0V-26H21V0Z", 0xffffff, 0xd3dbe0, dx: 6, dy: 0); b.solid("M-27 -24L-20 -32H20L27 -24Z", 0x2f7fd6, 0x1f5dab, dx: 4, dy: 0); b.box(-14, -40, 28, 9, 0, 0xffffff); b.solid("M-19 -38L-13 -45H13L19 -38Z", 0x2f7fd6, 0x1f5dab, dx: 4, dy: 0)
                b.solid("M-14 -45Q-14 -62 0 -65Q14 -62 14 -45Z", Self.gold, Self.goldShade); b.line("M-9 -47Q-9 -57 0 -61Q9 -57 9 -47", 0x2f7fd6, 2.4); b.dot(0, -67, 2.8, Self.goldShade); b.shape("M-5 0V-13Q0 -19 5 -13V0Z", Self.red); b.box(-16, -19, 6, 9, 1, Self.red); b.box(10, -19, 6, 9, 1, Self.red)
            }

        case .idKah:
            let yellow: UInt32 = 0xf6cd66, yellowShade: UInt32 = 0xd09f35
            c.box(4, 50, 88, 38, 0, yellowShade); c.box(4, 50, 82, 38, 0, yellow); battlements(4, 50, 88, yellow)
            for x in [10, 22, 68, 80] as [CGFloat] { c.shape("M\(x) 82V64Q\(x + 4) 57 \(x + 8) 64V82Z", 0xfdf3df); c.shape("M\(x + 2) 82V66Q\(x + 4) 62 \(x + 6) 66V82Z", 0x3c9c92) }
            solid("M30 88V32H66V88Z", 0xfad97f, yellowShade, dx: 5, dy: 0); battlements(30, 32, 36, 0xfad97f); c.shape("M35 88V56Q38 42 48 38Q58 42 61 56V88Z", 0xfdf3df); c.shape("M39 88V58Q41 48 48 45Q55 48 57 58V88Z", 0x2f7a5f); c.line("M48 46V88", 0x1f5a45, 1.6); c.line("M39 66H57", Self.gold, 1.6)
            for x in [27, 69] as [CGFloat] { c.box(x - 4.500, 18, 9, 70, 1, yellowShade); c.box(x - 4.500, 18, 6.500, 70, 1, yellow); c.line("M\(x - 4.500) 34H\(x + 4.500)M\(x - 4.500) 46H\(x + 4.500)", 0xfdf3df, 2); c.solid("M\(x - 5.500) 18Q\(x - 6) 9 \(x) 5Q\(x + 6) 9 \(x + 5.500) 18Z", 0x3c9c92, 0x27716a, dx: 2); c.line("M\(x) 5V0", Self.gold, 1.8) }
            solid("M39 31Q38 20 48 16Q58 20 57 31Z", 0x3c9c92, 0x27716a); c.line("M48 16V9", Self.gold, 2)

        case .xianWall:
            solid("M0 88L4 56H92L96 88Z", brick, brickShade, dx: 6, dy: 0); battlements(4, 56, 89, brick); c.line("M8 64H24M14 72H32M66 64H84M70 74H90M8 81H26M64 82H80", brickShade, 1.5); solid("M26 88L29 50H67L70 88Z", 0xbab7ac, brickShade, dx: 6, dy: 0); c.shape("M39 88V73Q48 60 57 73V88Z", dark); battlements(29, 51, 39, 0xbab7ac)
            c.box(24, 32, 48, 15, 0, 0x7a2b1d); c.box(24, 32, 43, 15, 0, 0xb0442f); for x in [28, 37, 46, 55, 63] as [CGFloat] { c.box(x, 36, 4.500, 7, 1, 0xffdf94) }
            eaves(48, 35, 34, 9, 0x4d7a63, 0x345845); c.box(30, 18, 36, 10, 0, 0xb0442f); for x in [34, 43, 52, 59] as [CGFloat] { c.box(x, 20, 4, 6, 1, 0xffdf94) }
            eaves(48, 20, 28, 11, 0x4d7a63, 0x345845); c.line("M34 9H62", Self.gold, 2); for x in [14, 82] as [CGFloat] { c.line("M\(x) 54V36", dark, 2); c.shape("M\(x) 36H\(x + 11)L\(x + 8) 40L\(x + 11) 44H\(x)Z", Self.red) }

        case .ironPagoda:
            let glaze: UInt32 = 0x9a6242, glazeShade: UInt32 = 0x6c3f28
            c.oval(48, 86, 32, 4, Self.leafShade); c.box(28, 82, 40, 5, 1, stone)
            for k in 0..<9 {
                let y = 74 - CGFloat(k) * 7.6, w = 15.5 - CGFloat(k) * 1.05
                c.box(48 - w, y, 2 * w, 8.5, 0, glazeShade); c.box(48 - w, y, 2 * w - 4.5, 8.5, 0, glaze); c.shape("M46 \(y + 7.5)V\(y + 3.5)Q48 \(y + 1) 50 \(y + 3.5)V\(y + 7.5)Z", 0x3a2015)
                c.shape("M\(48 - w - 4) \(y + 1)L\(48 - w) \(y - 2)H\(48 + w)L\(48 + w + 4) \(y + 1)Z", 0x4e8a63); c.line("M\(48 - w + 3) \(y + 5)H\(48 - w + 7)M\(48 + w - 8) \(y + 5)H\(48 + w - 5)", 0xd09a6e, 1.4)
            }
            solid("M39 12L48 3L57 12Z", 0x4e8a63, 0x32634a, dx: 3); c.line("M48 4V0", Self.gold, 2.4); ball(14, 78, 8, Self.leaf, Self.leafShade); ball(82, 77, 9, Self.leaf, Self.leafShade)

        case .dinosaur:
            // A long-necked sauropod.
            let hide: UInt32 = 0x6fb08a, hideShade: UInt32 = 0x468263
            c.oval(48, 85, 42, 4, Self.leafShade); c.line("M42 62V82M66 62V80", hideShade, 9)
            solid("M94 74Q84 48 66 44Q48 38 38 44Q34 30 30 18Q28 6 16 6Q4 6 4 15Q8 20 18 18Q22 34 24 50Q26 66 40 70H62Q76 68 80 64Q88 66 94 74Z", hide, hideShade, dx: 4, dy: 5); c.line("M34 62V83M58 62V83", hideShade, 10); c.line("M33 62V82M57 62V82", hide, 7)
            c.shape("M27 44Q30 60 42 66H58Q42 66 36 60Q29 54 27 44Z", 0xd9eec2); for (x, y) in [(50, 48), (60, 51), (69, 55), (44, 53), (31, 32), (54, 57)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.6, hideShade) }
            c.dot(14, 11, 2, 0x2a2f2c); c.line("M6 16Q11 18 15 16", hideShade, 1.6); c.line("M29.500 84H38M53.500 84H62", 0xfdf6e8, 2.4); c.line("M88 86Q86 76 80 74M88 86Q90 76 95 76M8 86Q4 78 0 78M8 86Q10 76 15 75", Self.leaf, 3)

        case .pingAn:
            let glass: UInt32 = 0x9cc4dc, glassShade: UInt32 = 0x6394b3
            c.oval(48, 86, 40, 3.5, 0x9db3bf); for (x, h, w) in [(8, 34, 15), (74, 40, 14), (22, 22, 11)] as [(CGFloat, CGFloat, CGFloat)] { c.box(x, 86 - h, w, h, 1, 0x8395a3); c.box(x, 86 - h, w - 4, h, 1, 0xb3c2cc); for y in stride(from: 90 - h, to: 82, by: 6) { c.line("M\(x + 3) \(y)H\(x + w - 6)", 0xe6eef2, 1.8) } }
            solid("M33 86L36 30L44 12H52L60 30L63 86Z", glass, glassShade, dx: 8, dy: 0); c.line("M48 12V-0.500", 0xc3d0d8, 2.4)
            c.line("M37 84L40 30L46 13M59 84L56 30L50 13M48 84V14", 0xeff6f9, 2); for y in [28, 42, 56, 70] as [CGFloat] { c.line("M\(36 - (y - 30) * 0.05) \(y)H\(60 + (y - 30) * 0.05)", 0x4c7c9b, 1.6) }; c.line("M39.500 42L48 28L56.500 42M38.500 70L48 56L57.500 70", 0x4c7c9b, 1.4)
        default: break
        }
    }
}
