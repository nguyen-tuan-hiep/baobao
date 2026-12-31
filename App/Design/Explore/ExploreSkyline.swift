import SwiftUI

/// Explore's towers, halls and houses that stand for a city: the fifth set.
extension ExploreArt {
    func drawSkyline(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let stone: UInt32 = 0xe6d5b0, stoneShade: UInt32 = 0xbfa877, granite: UInt32 = 0xc9ced1, graniteShade: UInt32 = 0x979fa6
        let glass: UInt32 = 0x9cc4dc, glassShade: UInt32 = 0x6394b3, pane: UInt32 = 0x4c7c9b, shine: UInt32 = 0xeff6f9
        let brick: UInt32 = 0xc4643f, brickShade: UInt32 = 0x964527, roof: UInt32 = 0x55636f, roofShade: UInt32 = 0x3c4853
        let ground: UInt32 = 0x9db3bf, water: UInt32 = 0x5fb6d6, foam: UInt32 = 0xc6ebfa, white: UInt32 = 0xffffff, whiteShade: UInt32 = 0xd3dbe0
        /// Rows of windows, from the first one's corner.
        func windows(_ x: CGFloat, _ y: CGFloat, _ columns: Int, _ rows: Int, dx: CGFloat, dy: CGFloat, w: CGFloat = 3, h: CGFloat = 4, _ color: UInt32) {
            for i in 0..<columns { for j in 0..<rows { c.box(x + CGFloat(i) * dx, y + CGFloat(j) * dy, w, h, min(w, h) * 0.2, color) } }
        }
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade)
        }

        switch self {
        case .bund:
            c.box(2, 82, 92, 6, 1, water); c.line("M6 85H20M36 85H54M70 85H88", foam, 1.6)
            solid("M3 44H27V82H3Z", stone, stoneShade); windows(7, 50, 3, 5, dx: 6, dy: 6, 0x7c6a48); solid("M9 44Q9 33 15 33Q21 33 21 44Z", 0x5f9e86, 0x3d7562, dx: 3); c.line("M15 33V27", 0x3d7562, 1.6)
            // The customs house and its clock, then the hotel with the green pyramid.
            solid("M29 48H61V82H29Z", stone, stoneShade); solid("M37 26H53V48H37Z", stone, stoneShade); solid("M40 16H50V26H40Z", stone, stoneShade, dx: 3); c.shape("M39 16L45 8L51 16Z", stoneShade)
            c.dot(45, 35, 6, 0x6b5938); c.dot(45, 35, 4.7, white); c.line("M45 35V31.5M45 35H47.5", 0x3c4853, 1.2); windows(33, 53, 5, 3, dx: 5.4, dy: 8, 0x7c6a48); c.box(42, 74, 6, 8, 2, 0x6b5938)
            solid("M64 42H93V82H64Z", 0xd6c39a, 0xab9465); solid("M67 42L78.5 18L90 42Z", 0x4fae93, 0x33806a, dx: 6, dy: 0); c.line("M78.5 18V11", 0x33806a, 1.6); windows(68, 48, 4, 5, dx: 6, dy: 6.4, 0x7c6a48)

        case .shanghaiTower:
            c.oval(48, 86, 38, 3.5, ground)
            for (x, h, w) in [(10, 30, 14), (72, 36, 14)] as [(CGFloat, CGFloat, CGFloat)] { c.box(x, 86 - h, w, h, 1, 0x8395a3); c.box(x, 86 - h, w - 4, h, 1, 0xb3c2cc); windows(x + 2, 90 - h, 2, Int(h / 7), dx: 4, dy: 6, w: 2.4, h: 3, shine) }
            // It turns as it climbs.
            solid("M31 86Q30 58 36 36Q39 16 43 4Q51 5 56 9Q57 26 61 46Q66 66 65 86Z", glass, glassShade, dx: 9, dy: 0)
            c.shape("M43 4Q51 5 56 9L52 16Q46 12 43 4Z", pane)
            c.line("M44 7Q50 34 42 58Q38 72 42 85", shine, 2.6); c.line("M52 14Q58 44 54 64Q52 76 55 85", pane, 1.8)
            for (y, a, b) in [(20, 40.5, 57), (33, 37.5, 59), (46, 35, 61), (59, 33, 63), (72, 32, 64.5)] as [(CGFloat, CGFloat, CGFloat)] { c.line("M\(a) \(y)Q48 \(y + 4) \(b) \(y)", pane, 1.5) }

        case .wukang:
            // Its sharp corner comes first, like a ship's bow.
            c.oval(48, 86, 44, 3.5, ground)
            solid("M40 22L6 32V86H40Z", brick, brickShade, dx: 0, dy: 0); c.shape("M56 22L90 32V86H56Z", brickShade)
            c.shape("M40 66L6 68V86H40Z", stone); c.shape("M56 66L90 68V86H56Z", stoneShade); c.shape("M40 20L6 30V34L40 26Z", stone); c.shape("M56 20L90 30V34L56 26Z", stoneShade)
            solid("M39 86V20Q48 14 57 20V86Z", stone, stoneShade, dx: 5, dy: 0)
            for i in 0..<5 { let y = 31 + CGFloat(i) * 7.6
                for k in 0..<4 { let d = CGFloat(k) * 8; c.box(32 - d, y + d * 0.16, 4, 4.6, 0.6, 0x5a2b1c); c.box(60 + d, y + d * 0.16, 4, 4.6, 0.6, 0x4a2216) }
                c.box(43, y - 2, 10, 4.4, 0.8, 0x6b5938)
            }
            for x in [10, 20, 30] as [CGFloat] { c.box(x, 73, 6.5, 13, 3, 0x6b5938); c.box(86 - x - 0.5 + 0, 73, 6.5, 13, 3, 0x54452b) }
            c.box(44, 72, 8, 14, 3.5, 0x54452b)

        case .cctv:
            c.oval(48, 86, 42, 3.5, ground)
            c.shape("M12 86L20 14H36L32 70H58L62 86Z", glass); c.shape("M32 70H60V50H74L84 86H50V80H31Z", glassShade)
            solid("M20 14L78 8L82 30L52 34L50 26L36 28L32 86H12Z", glass, glassShade, dx: 0, dy: 4); c.shape("M66 32L82 30L84 86H68Z", glassShade); c.shape("M32 72H68V86H31Z", 0x7fabc6)
            c.line("M20 24L32 40L16 56L31 72L14 84M34 27L20 40L33 56L16 72L30 85M36 20L48 26L62 12L78 24M50 12L62 30M70 34L82 48L69 62L83 76M82 34L69 48L83 62L70 78M34 80L46 73L56 85L66 74", shine, 1.6)

        case .eggTheatre:
            c.box(2, 72, 92, 15, 3, water); solid("M6 72Q8 34 48 32Q88 34 90 72Z", 0xb9c4cb, 0x8694a0, dx: 6, dy: 0)
            // The glass opens like a curtain.
            c.shape("M48 32Q36 48 30 72H66Q60 48 48 32Z", 0xf6d58c); c.line("M48 32Q41 50 38.500 72M48 32V72M48 32Q55 50 57.500 72M37 50H59M33.500 60H62.500", 0xc79a45, 1.4)
            c.line("M16 54Q24 42 38 36M12 64Q20 48 32 42", shine, 2); c.line("M80 54Q72 42 58 36M84 64Q76 48 64 42", 0xa4b1bb, 2)
            c.shape("M8 74H88Q80 86 48 87Q16 86 8 74Z", 0x8fcbe0); c.shape("M32 74H64Q58 84 48 85Q38 84 32 74Z", 0xf3dfa8); c.line("M12 79H26M70 79H84M40 82H56", foam, 1.6)

        case .drumTower:
            solid("M12 58H84V88H12Z", 0xb9473a, 0x8d2f26, dx: 6); c.box(10, 56, 76, 4, 1, Self.marble); for x in [25, 43, 61] as [CGFloat] { c.shape("M\(x) 88V74Q\(x) 68 \(x + 5) 68Q\(x + 10) 68 \(x + 10) 74V88Z", 0x4b2019) }
            c.box(20, 42, 56, 14, 1, Self.redShade); for x in [22, 32, 42, 52, 62, 71] as [CGFloat] { c.box(x, 42, 3, 14, 0.5, Self.red) }
            c.line("M20 52H76", Self.gold, 1.6); eaves(48, 42, 42, 10, roof, roofShade); c.line("M10 40Q48 47 86 40", 0x4fae93, 2)
            c.box(27, 25, 42, 8, 1, 0x2f7f8f); c.line("M29 29H67", Self.gold, 1.6); solid("M32 12H64Q68 21 84 23Q48 30 12 23Q28 21 32 12Z", roof, roofShade); c.line("M13 23.500Q48 30 83 23.500", 0x4fae93, 2); c.box(30, 10, 36, 3.4, 1.4, roofShade); c.shape("M30 13V6L35 10ZM66 13V6L61 10Z", roofShade)

        case .daxing:
            solid("M2 88Q8 74 48 74Q88 74 94 88Z", 0xc9ced1, 0x979fa6, dx: 0, dy: 3)
            // Six arms round a hall, as from the air.
            for a in stride(from: 0, to: 360, by: 60) as StrideTo<Double> { var p = c; p.translateBy(x: 48, y: 54); p.scaleBy(x: 1, y: 0.72); p.rotate(by: .degrees(a)); p.solid("M-11 0L-6 -46Q0 -51 6 -46L11 0Z", 0xf0a94e, 0xcf7f2c, dx: 3, dy: 0); p.line("M0 -10V-42", 0xffdf9f, 2.6) }
            c.oval(48, 54, 19, 14, 0xcf7f2c); c.oval(47, 53, 17, 12, 0xf0a94e); c.oval(47, 53, 7, 5, 0xffeec4); c.line("M47 41V48M47 58V65M30 53H40M54 53H64M35 44L42 50M59 44L52 50M35 62L42 56M59 62L52 56", 0xffdf9f, 1.8)
            var plane = c.about(76, 14, turn: 62); plane.translateBy(x: 76, y: 14); plane.shape("M0 -13Q3 -10 3 -4L14 4V7L3 4L2 10L6 13V15L0 13.500L-6 15V13L-2 10L-3 4L-14 7V4L-3 -4Q-3 -10 0 -13Z", white); plane.line("M0 -9V9", 0x7fb4dd, 1.6)

        case .waterCube:
            c.box(2, 80, 92, 7, 2, ground); solid("M5 34H91V80H5Z", 0x6fc0ea, 0x3d8fc4, dx: 7, dy: 3)
            for (x, y, r) in [(14, 43, 7), (28, 41, 6), (41, 45, 8), (57, 42, 7), (71, 44, 6.500), (82, 41, 4.500), (12, 58, 5.500), (24, 55, 7), (36, 60, 6), (50, 58, 7.500), (65, 57, 7), (78, 56, 6), (15, 71, 6.500), (29, 70, 6.500), (43, 73, 5.500), (56, 71, 5.500), (69, 71, 6.500), (81, 70, 5)] as [(CGFloat, CGFloat, CGFloat)] {
                c.dot(x, y, r, 0xd2f0fd); c.dot(x + 0.8, y + 0.8, r - 1.4, 0x8fd3f3); c.dot(x - r * 0.3, y - r * 0.3, r * 0.22, white)
            }
            c.box(40, 72, 16, 8, 1, 0x2d6f9c)

        case .binhaiLibrary:
            solid("M4 30Q4 18 16 18H80Q92 18 92 30V86H4Z", white, whiteShade, dx: 6, dy: 3); c.shape("M10 52Q26 24 48 24Q70 24 86 52Q70 82 48 82Q26 82 10 52Z", 0xb9c4cb)
            // Shelves run round the ball like the lids of an eye.
            for i in 0..<5 { let k = CGFloat(i) * 4.6; c.line("M\(12 + k) 52Q\(27 + k * 0.7) \(27 + k) 48 \(27 + k)Q\(69 - k * 0.7) \(27 + k) \(84 - k) 52M\(12 + k) 53Q\(27 + k * 0.7) \(79 - k) 48 \(79 - k)Q\(69 - k * 0.7) \(79 - k) \(84 - k) 53", i % 2 == 0 ? 0xf7fafb : 0xd8b98a, 3) }
            for (x, y, h) in [(27, 38, 0xd9483b), (35, 33, 0x3f8ecb), (60, 32, 0x5fb548), (69, 38, 0xf0a94e), (30, 67, 0x3f8ecb), (41, 73, 0xf0a94e), (57, 73, 0xd9483b), (66, 67, 0x5fb548)] as [(CGFloat, CGFloat, UInt32)] { c.box(x, y, 2, 4, 0.4, h); c.box(x + 2.5, y, 2, 4, 0.4, 0x8a5a35) }
            ball(48, 53, 13.5, 0xfff3cf, 0xe3c97f); c.dot(43.5, 48.5, 3, white)

        case .rafflesCity:
            c.box(2, 80, 92, 8, 2, water); c.line("M8 84H24M42 84H58M74 84H88", foam, 1.6); c.shape("M4 80L12 72H84L92 80Z", 0xb9c4cb)
            for (x, h, bend) in [(8, 42, -3), (22, 50, -2), (37, 62, -1), (51, 62, 1), (65, 50, 2), (79, 42, 3)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) 74Q\(x + bend * 2) \(74 - h / 2) \(x + bend) \(74 - h)L\(x + bend + 9) \(74 - h - 3)Q\(x + bend * 2 + 10) \(74 - h / 2) \(x + 10) 74Z", glass, glassShade, dx: 3.5, dy: 0)
                for k in stride(from: 78 - h, to: 72, by: 6) { c.line("M\(x + bend + 1) \(k)H\(x + bend + 6)", shine, 1.4) }
            }
            // The long bridge lies on top of the middle four.
            solid("M15 25Q16 19 22 19H74Q80 19 81 25Q80 29 74 29H22Q16 29 15 25Z", 0xf2f7f9, 0xa9bcc8, dx: 3, dy: 3); c.line("M20 23H76", pane, 1.8)

        case .liziba:
            solid("M20 6H78V88H20Z", 0xe9dcc3, 0xbfae8c, dx: 8, dy: 0); c.box(18, 4, 62, 4, 1, 0xa8977a); windows(26, 12, 7, 4, dx: 7, dy: 7, w: 4, h: 4.4, 0x6b8ba0); windows(26, 66, 7, 3, dx: 7, dy: 7, w: 4, h: 4.4, 0x6b8ba0)
            c.box(24, 40, 50, 22, 2, 0x3c4853); c.box(0, 57, 96, 5, 1, 0x979fa6); c.box(0, 57, 96, 2.5, 1, 0xc9ced1); c.box(6, 62, 6, 26, 1, 0x979fa6)
            solid("M0 43H50Q58 44 60 57H0Z", 0xf2f5f6, 0xc3ccd2, dx: 3); c.box(0, 52, 59, 2.6, 0.5, 0x4fae5f); for x in [3, 14, 25, 36] as [CGFloat] { c.box(x, 46, 8, 5, 1, 0x3f6079) }; c.shape("M47 46H51Q55 47 56.500 51H47Z", 0x3f6079)
            c.oval(86, 85, 9, 4, Self.leafShade); ball(86, 77, 7.5, Self.leaf, Self.leafShade)

        case .stoneHouse:
            for x in [10, 66] as [CGFloat] { solid("M\(x) 34H\(x + 20)V88H\(x)Z", granite, graniteShade); solid("M\(x) 34L\(x + 10) 3L\(x + 20) 34Z", 0xb5bcc1, 0x7f8991, dx: 5, dy: 0); c.box(x + 6, 40, 8, 15, 4, 0x55636f); c.line("M\(x + 10) 40V55", granite, 1.4); c.dot(x + 10, 65, 4.6, 0x55636f); c.box(x + 6, 74, 8, 14, 4, 0x6e4a32); c.shape("M\(x - 1) 35V26L\(x + 2) 35ZM\(x + 21) 35V26L\(x + 18) 35Z", graniteShade) }
            solid("M30 46L48 28L66 46V88H30Z", granite, graniteShade, dx: 4, dy: 0); c.line("M48 28V19M44.500 22.500H51.500", 0x7f8991, 2.2)
            c.dot(48, 54, 9.5, 0x7f8991); c.dot(48, 54, 7.6, 0x3f7fb8); for (x, y, h) in [(48, 49.5, 0xd9483b), (52, 54, 0xf0c04e), (48, 58.500, 0xd9483b), (44, 54, 0xf0c04e)] as [(CGFloat, CGFloat, UInt32)] { c.dot(x, y, 2.1, h) }
            c.shape("M39 88V77Q40 69 48 66Q56 69 57 77V88Z", 0x7f8991); c.shape("M42 88V78Q43 72 48 70Q53 72 54 78V88Z", 0x6e4a32); c.line("M48 71V88", 0x4b3020, 1.4)

        case .clockTower:
            c.box(4, 84, 88, 4, 1, granite); solid("M32 84V32H64V84Z", brick, brickShade, dx: 7, dy: 0)
            for y in [44, 58, 72] as [CGFloat] { c.box(31, y, 34, 2.6, 0.4, granite) }; for x in [32, 60.500] as [CGFloat] { c.box(x, 32, 3.5, 52, 0.5, 0xf0e6da) }; c.box(44, 48, 8, 9, 3.5, 0x5a2b1c); c.box(44, 62, 8, 9, 3.5, 0x5a2b1c); c.box(43, 74, 10, 10, 4, 0x4b2019)
            c.box(29, 28, 38, 5, 1, 0xf0e6da); c.dot(48, 38, 0, white); solid("M36 14H60V28H36Z", 0xf0e6da, 0xc9baa8, dx: 4, dy: 0); c.dot(48, 21, 6.4, 0x3c4853); c.dot(48, 21, 5.2, white); c.line("M48 21V17.500M48 21L50.500 22.500", 0x3c4853, 1.2)
            c.shape("M37 14Q38 5 48 5Q58 5 59 14Z", 0xf0e6da); c.shape("M50 14Q56 8 50 5.200Q58 6 59 14Z", 0xc9baa8); c.line("M48 5V-2", graniteShade, 1.8); for (x, y) in [(12, 76), (84, 76)] as [(CGFloat, CGFloat)] { c.line("M\(x) 84V\(y - 14)", Self.bark, 2.6); for d in ["Q-8 -20 -12 -8", "Q8 -20 12 -8", "Q-4 -24 -6 -2", "Q4 -24 6 -2"] { var p = c; p.translateBy(x: x, y: y); p.line("M0 -14" + d, Self.leaf, 3) } }

        case .macauTower:
            c.oval(48, 86, 28, 3.5, ground); c.line("M40 86L45.500 34M56 86L50.500 34", graniteShade, 4.5); solid("M43.500 86L45.500 34H50.500L52.500 86Z", 0xe6eaec, 0xb3bcc2, dx: 2.5, dy: 0); c.line("M41.500 72H54.500M43 58H53", graniteShade, 2.2)
            c.line("M48 1V20", 0xd9483b, 1.8); c.box(46, 10, 4, 12, 1, granite)
            solid("M40 22H56L60 27H36Z", granite, graniteShade); solid("M31 27H65L62 36Q48 41 34 36Z", glass, glassShade); c.line("M33 31H63", shine, 2); c.box(30, 25.500, 36, 2.6, 1.2, 0xe6eaec); c.line("M40 33.500V37M48 34V38M56 33.500V37", pane, 1.4)

        case .gateEast:
            c.oval(48, 86, 40, 3.5, ground)
            solid("M14 86Q18 40 26 20Q33 6 48 6Q63 6 70 20Q78 40 82 86H60Q60 54 54 40Q51 33 48 33Q45 33 42 40Q36 54 36 86Z", glass, glassShade, dx: 6, dy: 0)
            c.line("M20 84Q25 40 33 22Q39 12 48 12M29 84Q31 46 38 31Q42 24 48 24", shine, 2); c.line("M76 84Q71 40 63 22Q58 13 48 12", pane, 1.6)
            for y in [30, 42, 54, 66, 78] as [CGFloat] { let d = (y - 30) * 0.13; c.line("M\(24.5 - d) \(y)H\(41 - d * 0.7)M\(55 + d * 0.7) \(y)H\(71.5 + d)", pane, 1.3) }

        case .erqi:
            c.box(10, 80, 76, 8, 1, granite); c.box(14, 76, 68, 5, 1, Self.marble)
            for (i, w) in ([15, 14, 13.5, 13, 12.5, 12] as [CGFloat]).enumerated() { let y = 76 - CGFloat(i) * 9.4
                for x in [35, 61] as [CGFloat] { c.box(x - w * 0.62, y - 9, w * 1.24, 9, 0.5, 0xf4ead6); c.box(x + w * 0.2, y - 9, w * 0.42, 9, 0.5, 0xd2c3a4); c.box(x - 2.4, y - 6.4, 4.8, 5, 2, 0x6b8ba0); eaves(x, y - 7.6, w, 3.6, 0x4fae93, 0x33806a) }
            }
            c.box(39, 60, 18, 16, 0, 0xe6d9bf); c.box(43, 66, 10, 10, 4, 0x8d2f26)
            solid("M38 11H58V21H38Z", 0xf4ead6, 0xd2c3a4, dx: 3); c.dot(48, 16, 4, white); c.line("M48 16V13.500M48 16H50", 0x3c4853, 1); eaves(48, 12, 14, 5, 0x4fae93, 0x33806a)
            var s = c; s.translateBy(x: 48, y: 1.5); s.shape("M0 -5L1.500 -1.600L5 -1.600L2.200 0.600L3.200 4L0 2L-3.200 4L-2.200 0.600L-5 -1.600L-1.500 -1.600Z", 0xe0392b)

        case .qingdaoCathedral:
            for x in [12, 64] as [CGFloat] { solid("M\(x) 32H\(x + 20)V88H\(x)Z", 0xf0dcae, 0xc7ac73); solid("M\(x - 1.5) 32L\(x + 10) 7L\(x + 21.5) 32Z", 0xd8603f, 0xa53f26, dx: 6, dy: 0); c.line("M\(x + 10) 7V-1M\(x + 7) 2H\(x + 13)", 0x7c6a48, 1.8); for y in [38, 52] as [CGFloat] { c.box(x + 4, y, 5, 10, 2.5, 0x7c6a48); c.box(x + 11, y, 5, 10, 2.5, 0x7c6a48) }; c.line("M\(x) 49H\(x + 20)M\(x) 65H\(x + 20)", 0xc7ac73, 1.6); c.box(x + 6, 72, 8, 16, 4, 0x6e4a32) }
            solid("M32 48L48 36L64 48V88H32Z", 0xf0dcae, 0xc7ac73, dx: 4, dy: 0); c.dot(48, 57, 7.4, 0x7c6a48); c.dot(48, 57, 5.4, 0x8fbfdc); c.line("M48 51.500V62.500M42.500 57H53.500", 0x7c6a48, 1.4); c.box(41, 70, 14, 18, 7, 0xc7ac73); c.box(43.5, 73, 9, 15, 4.5, 0x6e4a32)

        case .harbinTheatre:
            c.oval(48, 84, 46, 4.5, foam)
            solid("M2 82Q10 60 30 54Q44 28 66 26Q58 40 66 50Q84 54 94 82Z", white, whiteShade, dx: 4, dy: 3)
            // Folds of snow and a crest of glass.
            c.shape("M40 82Q36 60 50 44Q58 34 66 26Q58 40 62 54Q64 70 54 82Z", 0xe3ebef); c.shape("M47 82Q45 64 54 52Q56 66 51 82Z", 0x8fb7cf); c.line("M50 60L53 62M48.500 67L53 69M48 74L52 76", shine, 1.2)
            c.line("M8 78Q18 62 34 58M20 80Q26 68 37 64M70 56Q82 64 88 78M68 66Q76 70 80 80", 0xb9c9d2, 1.8); c.shape("M22 82Q28 72 38 72L38 82Z", 0xd9a566); c.oval(24, 85, 14, 1.6, white)

        case .bellTower:
            solid("M12 62H84V88H12Z", 0xa8a59b, 0x7f7c74, dx: 6); c.line("M13 69H83M13 76H83M13 83H83", 0x8f8c84, 1.2); for x in stride(from: 12, to: 82, by: 8) as StrideTo<CGFloat> { c.box(x, 58, 5, 5, 0.5, 0xa8a59b) }; c.shape("M40 88V76Q40 68 48 68Q56 68 56 76V88Z", 0x3b3a37)
            func storey(_ y: CGFloat, _ w: CGFloat) { c.box(48 - w, y, 2 * w, 9, 0.5, Self.redShade); for i in 0..<6 { c.box(48 - w + CGFloat(i) * (2 * w - 3) / 5, y, 3, 9, 0.5, Self.red) } }
            storey(50, 26); eaves(48, 51, 38, 8, 0x3f9d72, 0x2a7452); storey(34, 22); eaves(48, 36, 34, 8, 0x3f9d72, 0x2a7452); c.line("M22 45H74", Self.gold, 1.6)
            solid("M48 7Q52 20 80 27Q48 34 16 27Q44 20 48 7Z", 0x3f9d72, 0x2a7452, dx: 7); c.line("M17.500 27.200Q48 34 78.500 27.200", Self.gold, 1.8); ball(48, 6, 4, Self.gold, Self.goldShade)

        case .climbingPanda:
            solid("M4 36H92V88H4Z", 0x8395a3, 0x64757f, dx: 6, dy: 0); c.box(2, 32, 92, 6, 1.5, 0xc9ced1); windows(9, 44, 3, 6, dx: 7, dy: 7, w: 5, h: 5, 0xb9d6e6); windows(69, 44, 3, 6, dx: 7, dy: 7, w: 5, h: 5, 0xb9d6e6)
            // Seen from behind, over the edge of the roof.
            let coat: UInt32 = 0xf7f3ea, coatShade: UInt32 = 0xd9d2c4, black: UInt32 = 0x4b525d, blackShade: UInt32 = 0x353b45
            ball(35, 12, 6.5, black, blackShade); ball(61, 12, 6.5, black, blackShade); c.line("M34 42Q26 36 27 29M62 42Q70 36 69 29", black, 10); solid("M28 23Q28 7 48 7Q68 7 68 23Q68 37 48 37Q28 37 28 23Z", coat, coatShade)
            solid("M27 58Q27 36 48 36Q69 36 69 58Q69 80 48 80Q27 80 27 58Z", coat, coatShade); solid("M28 47Q33 36 48 36Q63 36 68 47Q58 52 48 51Q38 52 28 47Z", black, blackShade); ball(48, 75, 4.6, coat, coatShade)
            ball(32, 78, 8.5, black, blackShade); ball(64, 78, 8.5, black, blackShade); c.oval(32, 79, 4, 4.4, 0x89919c); c.oval(64, 79, 4, 4.4, 0x89919c)

        case .moonHotel:
            c.box(2, 72, 92, 16, 3, water); c.shape("M22 74Q26 86 48 87Q70 86 74 74Z", 0x8fcbe0); c.line("M8 78H20M76 78H88M38 83H58", foam, 1.6)
            c.stroke(Path(ellipseIn: CGRect(x: 17, y: 11, width: 64, height: 62)), with: .color(Color(hex: glassShade)), lineWidth: 15); c.stroke(Path(ellipseIn: CGRect(x: 15.500, y: 10, width: 64, height: 62)), with: .color(Color(hex: 0xe4eef3)), lineWidth: 12)
            for r in [27.5, 31.5, 35.5] as [CGFloat] { c.stroke(Path(ellipseIn: CGRect(x: 47.5 - r, y: 41 - r, width: 2 * r, height: 2 * r)), with: .color(Color(hex: 0x8fb7cf)), lineWidth: 1.4) }
            c.box(2, 72, 92, 4, 1, 0x4d9fbe); solid("M10 72Q12 66 24 66H72Q84 66 86 72Z", white, whiteShade)

        case .ordosMuseum:
            c.oval(48, 85, 46, 4, 0xe0b368); solid("M4 84Q0 56 18 46Q30 26 54 30Q80 26 90 52Q98 72 90 84Z", 0xc98a4b, 0x8f5a2b, dx: 7, dy: 4)
            c.line("M10 60Q40 48 90 58M6 70Q44 60 93 70M20 47Q48 38 84 45", 0xe5b073, 1.8); c.line("M30 36L26 82M46 31L45 82M62 31L66 82M77 36L84 80", 0xb0733a, 1.2)
            c.shape("M36 84Q34 66 48 62Q62 64 60 84Z", 0x4b2f1c); c.shape("M41 84Q40 72 48 68Q56 70 55 84Z", 0xf6d58c); c.shape("M58 42Q68 38 78 44Q70 50 60 48Z", 0x4b2f1c); c.shape("M16 60Q22 54 28 57Q24 64 17 65Z", 0x4b2f1c)
        default: break
        }
    }
}
