import SwiftUI

/// Explore's buildings and monuments.
extension ExploreArt {
    func drawBuilding(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }

        switch self {
        case .greatWall:
            let stone: UInt32 = 0xdcc59c, stoneShade: UInt32 = 0xb2966c, dark: UInt32 = 0x6b5238
            solid("M46 88Q56 40 74 34Q90 40 95 88Z", 0x7cb98a, 0x5a9670, dx: 7, dy: 0)
            // The far tower and the wall climbing to it.
            solid("M70 24H86V42H70Z", stone, stoneShade, dx: 4, dy: 0)
            for x in [69, 75.3, 81.6] as [CGFloat] { c.box(x, 19.5, 4.4, 5.5, 0.8, stone) }
            c.box(75.5, 29, 5, 7, 2.2, dark)
            solid("M58 60L74 40H86L66 74H58Z", stone, stoneShade, dx: 5, dy: 0)
            c.line("M59 57L73 39.5", stoneShade, 2)
            solid("M1 88Q8 62 30 60Q60 54 78 68Q90 76 94 88Z", Self.leaf, Self.leafShade, dx: 8, dy: 0)
            solid("M2 74L32 56V72L10 88H2Z", stone, stoneShade, dx: 3, dy: 0)
            for (x, y) in [(3, 69.5), (11, 64.7), (19, 59.9)] as [(CGFloat, CGFloat)] { c.box(x, y, 5, 7, 0.8, stone) }
            solid("M27 36H61V84H27Z", stone, stoneShade, dx: 9, dy: 0)
            for x in [25, 34, 43, 52] as [CGFloat] { c.box(x, 28, 6.2, 9, 1, stone) }
            c.box(58.5, 28, 4.5, 9, 1, stoneShade)
            c.box(25, 35, 38, 4, 1, stoneShade)
            for x in [31, 41, 51] as [CGFloat] { c.box(x, 46, 6, 9, 3, dark) }
            c.shape("M38 84V71Q38 65 44 65Q50 65 50 71V84Z", dark)
            solid("M12 88Q30 78 50 84Q70 78 88 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 2)

        case .forbiddenCity:
            let roof: UInt32 = 0xf4b932, roofShade: UInt32 = 0xcf8d1d
            for (x, y) in [(3, 83.5), (9, 79)] as [(CGFloat, CGFloat)] {
                c.box(x, y, 96 - 2 * x, 5, 1.5, Self.marbleShade); c.box(x, y, 96 - 2 * x, 3, 1.4, Self.marble)
            }
            c.shape("M40 79H56L59 88H37Z", Self.marbleShade); c.line("M40.5 82H55.5M39.5 85.5H56.5", Self.marble, 1.6)
            solid("M14 60H82V79H14Z", Self.red, Self.redShade, dx: 10, dy: 0)
            c.box(41, 64, 14, 15, 1, 0x6e1f1a); c.line("M48 65V79", Self.gold, 1.4)
            for x in [18, 29.5, 59, 70.5] as [CGFloat] { c.box(x, 65, 7.5, 9, 1, 0x7f241c) }
            c.line("M15 61.5H81", 0x2f8f7a, 3)
            solid("M23 48H73Q78 56 93 60Q48 65 3 60Q18 56 23 48Z", roof, roofShade, dx: 10)
            c.line("M4 60.2Q48 65 92 60.2", Self.goldShade, 1.6)
            solid("M26 40H70V49H26Z", Self.red, Self.redShade, dx: 7, dy: 0); c.line("M27 47.5H69", 0x2f8f7a, 2.4)
            c.box(43, 40.5, 10, 6.5, 1, 0x274f9e)
            solid("M31 20H65Q69 34 86 40Q48 45 10 40Q27 34 31 20Z", roof, roofShade, dx: 10)
            c.line("M11 40.2Q48 45 85 40.2", Self.goldShade, 1.6)
            c.line("M41 24L38 38M48 24V39M55 24L58 38", roofShade, 1.6)
            c.line("M31 19.5H65", Self.goldShade, 4)
            c.line("M31 19V13.5M65 19V13.5", Self.goldShade, 3.6)

        case .terracottaArmy:
            let clay: UInt32 = 0xcb9670, clayShade: UInt32 = 0xa06f4e, dark: UInt32 = 0x7d5239
            c.box(22, 84, 52, 5, 2, 0x9b8468); c.box(22, 84, 52, 2.8, 1.4, 0xbfa888)
            solid("M35 72H46V85H33Z", clay, clayShade); solid("M50 72H61L63 85H50Z", clay, clayShade)
            solid("M28 41Q19 45 19 58L23 70H31L30 52Z", clay, clayShade, dx: 3); solid("M68 41Q77 45 77 58L73 70H65L66 52Z", clay, clayShade, dx: 3)
            ball(27, 71, 4.2, clay, clayShade); ball(69, 71, 4.2, clay, clayShade)
            solid("M31 62H65L70 76Q48 81 26 76Z", clay, clayShade, dx: 7)
            // Armour: plates in rows, tied with cord.
            solid("M28 42Q48 34 68 42L66 66Q48 71 30 66Z", 0xb07c57, 0x8b5d3f, dx: 7)
            c.line("M30 49Q48 54 66 49M30.5 57Q48 62 65.5 57", dark, 1.6)
            c.line("M39 43V68M48 44V69M57 43V68", dark, 1.6)
            solid("M36 35Q48 41 60 35L62 41Q48 49 34 41Z", clay, clayShade, dx: 4)
            solid("M36 20Q36 9 48 9Q60 9 60 20Q60 37 48 38Q36 37 36 20Z", clay, clayShade)
            ball(54, 6.5, 5, dark, 0x63402c)
            c.shape("M35.5 21Q35 7.5 48 7.5Q61 7.5 60.5 21Q58 14 48 14Q38 14 35.5 21Z", dark)
            c.dot(43.5, 22, 1.5, 0x4b2f20); c.dot(52.5, 22, 1.5, 0x4b2f20)
            c.line("M40.5 18.5L45 18M51 18L55.5 18.5M48 22V27", dark, 1.4)
            c.line("M42.5 30Q46 28 48 29.5Q50 28 53.5 30", dark, 1.8)

        case .potala:
            let wall: UInt32 = 0xf6f0e2, wallShade: UInt32 = 0xd6cbb4, maroon: UInt32 = 0x8f2f2a, pane: UInt32 = 0x5a3b34
            solid("M1 88Q12 70 48 68Q84 70 95 88Z", 0xb7a078, 0x95805c, dx: 8, dy: 0)
            solid("M6 80L10 48H36V80Z", wall, wallShade, dx: 5, dy: 0); solid("M60 80V44H86L90 80Z", wall, wallShade, dx: 7, dy: 0)
            c.box(9.6, 46, 26, 4, 0.8, maroon); c.box(60, 42, 26.4, 4, 0.8, maroon)
            solid("M30 72L33 26H63L66 72Z", 0xb8402f, 0x8c2c22, dx: 8, dy: 0)
            c.box(32.6, 25, 30.8, 4.5, 0.8, 0x6e211b)
            solid("M23 82L27 58H69L73 82Z", wall, wallShade, dx: 9, dy: 0); c.box(26.6, 56, 42.8, 4, 0.8, maroon)
            c.line("M15 55V58M22 55V58M29 55V58M14.5 65V68M22 65V68M66 51V54M73 51V54M80 51V54M75.5 61V64M82 61V64", pane, 2.6)
            c.line("M39 34V37M45 34V37M51 34V37M57 34V37M38.5 43V46M45 43V46M51 43V46M57.5 43V46", 0xf0c987, 2.6)
            c.line("M34 65V68M41 65V68M48 65V68M55 65V68M62 65V68M40 74V77M48 74V77M56 74V77", pane, 2.6)
            for (x, y, w) in [(40, 25, 7), (56, 25, 7), (48, 21, 9)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x - w * 0.6) \(y - 5)H\(x + w * 0.6)L\(x + w) \(y)H\(x - w)Z", Self.gold, Self.goldShade, dx: 3)
                c.line("M\(x) \(y - 5)V\(y - 8)", Self.goldShade, 1.8)
            }
            // The stairs up the hill.
            c.line("M12 86L34 80L16 76", wall, 3); c.line("M84 86L62 81L80 77", wall, 3)

        case .leshanBuddha:
            let cliff: UInt32 = 0xc98363, cliffShade: UInt32 = 0xa26247, stone: UInt32 = 0xe2c9a4, stoneShade: UInt32 = 0xbb9c76
            solid("M4 86V28Q8 14 24 15Q48 6 72 15Q88 14 92 28V86Z", cliff, cliffShade, dx: 7, dy: 0)
            c.shape("M22 86V36Q22 15 48 15Q74 15 74 36V86Z", 0x86503a)
            for (x, y, r) in [(10, 20, 7), (21, 14, 7), (33, 10, 6), (63, 10, 6), (75, 14, 7), (86, 20, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            solid("M31 47Q48 39 65 47L68 66H28Z", stone, stoneShade, dx: 6)
            c.line("M42 46Q48 58 54 46", stoneShade, 2)
            solid("M27 62Q36 58 45 62V84H29Z", stone, stoneShade, dx: 4); solid("M51 62Q60 58 69 62L67 84H51Z", stone, stoneShade, dx: 4)
            solid("M31 47Q25 50 26 62Q30 67 37 65L35 55Z", stone, stoneShade, dx: 2); solid("M65 47Q71 50 70 62Q66 67 59 65L61 55Z", stone, stoneShade, dx: 2)
            c.oval(37, 84, 8, 3.4, stone); c.oval(59, 84, 8, 3.4, stoneShade)
            c.box(35, 27, 4, 14, 2, stoneShade); c.box(57, 27, 4, 14, 2, stoneShade)
            solid("M37.5 30Q37.5 20 48 20Q58.5 20 58.5 30Q58.5 42 48 43Q37.5 42 37.5 30Z", stone, stoneShade, dx: 3.5)
            c.shape("M37 30Q36 18.5 48 18Q60 18.5 59 30Q56 24.5 48 24.5Q40 24.5 37 30Z", 0x6f5b4a); c.dot(48, 18, 4, 0x6f5b4a)
            c.line("M42.5 31.5Q44.5 32.7 46.5 31.5M49.5 31.5Q51.5 32.7 53.5 31.5M45.5 37.8Q48 39.3 50.5 37.8", 0x8a6c4d, 1.5)
            solid("M2 88Q2 83 14 84.5Q30 82.5 48 85.5Q66 82.5 82 84.5Q94 83 94 88Z", 0x6fc0e6, 0x4a9cc6, dx: 0, dy: 2)

        case .mogao:
            let sand: UInt32 = 0xe8c68f, sandShade: UInt32 = 0xc89e66, wood: UInt32 = 0xc9583f, woodShade: UInt32 = 0x9d3f2d, tile: UInt32 = 0x7d8c93, tileShade: UInt32 = 0x5d6b73
            solid("M1 88V40Q8 28 22 30Q34 18 50 22Q70 16 80 30Q92 30 95 44V88Z", sand, sandShade, dx: 7, dy: 0)
            for (x, y) in [(7, 48), (17, 45), (8, 66), (18, 66), (74, 46), (84, 50), (73, 66), (83, 67)] as [(CGFloat, CGFloat)] {
                c.box(x, y, 6.5, 9.5, 3, 0x7a5535)
            }
            c.line("M4 61.5H26M70 61.5H92M4 80H26M70 80H92", sandShade, 1.8)
            // The nine storeys over the great Buddha, five of them drawn.
            for (i, w) in ([21, 19, 17, 14.5, 12] as [CGFloat]).enumerated() {
                let y = 88 - CGFloat(i) * 13
                solid("M\(48 - w + 3) \(y - 10)H\(48 + w - 3)V\(y)H\(48 - w + 3)Z", wood, woodShade, dx: 5, dy: 0)
                c.line("M\(48 - w * 0.4) \(y - 5)V\(y - 1)M48 \(y - 5)V\(y - 1)M\(48 + w * 0.4) \(y - 5)V\(y - 1)", 0x6b2519, 2.4)
                solid("M\(48 - w + 2) \(y - 14)H\(48 + w - 2)Q\(48 + w) \(y - 10) \(48 + w + 5) \(y - 9)Q48 \(y - 5.5) \(48 - w - 5) \(y - 9)Q\(48 - w) \(y - 10) \(48 - w + 2) \(y - 14)Z", tile, tileShade, dx: 5)
            }
            solid("M48 9L60 22H36Z", tile, tileShade, dx: 4); ball(48, 9, 2.8, Self.gold, Self.goldShade)

        case .tulou:
            let earth: UInt32 = 0xe7c385, earthShade: UInt32 = 0xc19a5d, tile: UInt32 = 0x6d6763, tileShade: UInt32 = 0x504b49, wood: UInt32 = 0xb5783f
            solid("M2 82Q48 70 94 82Q80 90 48 90Q16 90 2 82Z", Self.leaf, Self.leafShade, dx: 3, dy: 2)
            solid("M7 44V70Q12 86 48 86Q84 86 89 70V44Z", earth, earthShade, dx: 13, dy: 0)
            c.oval(48, 42, 46, 21, tileShade); c.oval(48, 40.5, 46, 21, tile)
            // Looking down into the yard: galleries round it, the hall in the middle.
            c.oval(48, 42, 30, 12.5, 0x7b4e28); c.oval(48, 45, 28, 10.5, wood)
            c.line("M24 45V51M31 47.5V54M39 49.5V55.5M48 50V56M57 49.5V55.5M65 47.5V54M72 45V51", 0x7b4e28, 1.6)
            c.oval(48, 46, 19, 6.4, 0xefdcb2)
            c.oval(48, 44.5, 10.5, 4.6, tileShade); c.oval(48, 43.5, 10.5, 4.6, tile); c.oval(48, 43.3, 4.5, 1.7, 0xefdcb2)
            c.line("M6 47L15 41M17 56L25 50M34 61.5L37 54.5M62 61.5L59 54.5M79 56L71 50M90 47L81 41", tileShade, 1.6)
            c.shape("M42 86V75Q42 69.5 48 69.5Q54 69.5 54 75V86Z", 0xf3e3bd); c.shape("M44 86V75.5Q44 71.5 48 71.5Q52 71.5 52 75.5V86Z", 0x6a3d22)
            c.line("M17 67.5V69.5M26 71V73M35 73V75M61 73V75M70 71V73M79 67.5V69.5", 0x6a4a2a, 2.8)

        case .yellowCrane:
            let roof: UInt32 = 0xf6bd38, roofShade: UInt32 = 0xd08c1f
            c.box(14, 83, 68, 5.5, 1.5, Self.marbleShade); c.box(14, 83, 68, 3.2, 1.5, Self.marble)
            for (i, w) in ([27, 24, 21, 18, 15] as [CGFloat]).enumerated() {
                let y = 83 - CGFloat(i) * 13.5
                solid("M\(48 - w + 6) \(y - 10)H\(48 + w - 6)V\(y)H\(48 - w + 6)Z", 0xe9d5b0, 0xc7ac80, dx: 6, dy: 0)
                c.line("M\(48 - w + 8) \(y - 7)V\(y)M\(48 - (w - 8) / 3) \(y - 7)V\(y)M\(48 + (w - 8) / 3) \(y - 7)V\(y)M\(48 + w - 8) \(y - 7)V\(y)", Self.red, 2.2)
                c.line("M\(48 - w + 6) \(y - 2)H\(48 + w - 6)", Self.redShade, 1.6)
                // The corners fly up like wings.
                solid("M\(48 - w + 6) \(y - 14)H\(48 + w - 6)Q\(48 + w) \(y - 11) \(48 + w + 6) \(y - 14)Q\(48 + w + 3) \(y - 7) \(48 + w - 4) \(y - 7.5)H\(48 - w + 4)Q\(48 - w - 3) \(y - 7) \(48 - w - 6) \(y - 14)Q\(48 - w) \(y - 11) \(48 - w + 6) \(y - 14)Z", roof, roofShade, dx: 6)
            }
            solid("M48 5Q50 13 59 17H37Q46 13 48 5Z", roof, roofShade, dx: 4); ball(48, 5, 2.8, Self.gold, Self.goldShade)

        case .suzhouGarden:
            let plaster: UInt32 = 0xf7f3e8, plasterShade: UInt32 = 0xdcd4c2, tile: UInt32 = 0x56616b, tileShade: UInt32 = 0x3f4850
            solid("M5 36H91V84H5Z", plaster, plasterShade, dx: 9, dy: 0)
            // Through the moon gate: a pavilion over the pond.
            var gate = c; gate.clip(to: Path(ellipseIn: CGRect(x: 26, y: 38, width: 44, height: 44)))
            gate.box(20, 34, 56, 32, 0, 0xcdeaf6); gate.box(20, 64, 56, 22, 0, 0x7cc6d8)
            for (x, y, r) in [(28, 60, 9), (68, 58, 10), (60, 62, 7)] as [(CGFloat, CGFloat, CGFloat)] { Flat.ball(gate, x, y, r, Self.leaf, Self.leafShade) }
            gate.line("M41 56V68M55 56V68", Self.redShade, 2.4); gate.box(37, 66, 22, 3, 1, Self.marbleShade)
            gate.solid("M48 42Q50 50 64 53Q60 57 48 57Q36 57 32 53Q46 50 48 42Z", tile, tileShade, dx: 4)
            gate.oval(38, 76, 6, 2, Self.leaf); gate.oval(54, 79, 7, 2.2, Self.leafShade); gate.dot(38, 74, 2.4, 0xf48fb1)
            c.stroke(Path(ellipseIn: CGRect(x: 26, y: 38, width: 44, height: 44)), with: .color(.scene(tile)), lineWidth: 3)
            solid("M1 36Q4 29 14 28H82Q92 29 95 36Q48 40 1 36Z", tile, tileShade, dx: 6)
            c.line("M16 30V35M27 30V36M38 30V36.5M48 30V36.5M58 30V36.5M69 30V36M80 30V35", tileShade, 1.8)
            c.line("M12 27.5H84", tileShade, 3)
            c.line("M80 84V46M86 84V52", Self.leafShade, 2.6)
            for (x, y, t) in [(80, 48, 30), (80, 58, -35), (86, 55, 35), (86, 66, -30), (80, 68, 32)] as [(CGFloat, CGFloat, Double)] {
                c.about(x, y, turn: t).oval(x, y - 5, 2.4, 6.5, Self.leaf)
            }
            solid("M8 85L10 72Q13 66 17 71L20 76Q24 77 25 85Z", 0xa9b3b8, 0x838e95, dx: 4)
            c.box(3, 83.5, 90, 4.5, 1.5, 0xb9ae98)

        case .cantonTower:
            let steel: UInt32 = 0x7d8fe0, steelShade: UInt32 = 0x5a68b8, glow: UInt32 = 0xf08fc0
            c.oval(48, 86, 27, 4, 0x9db3bf)
            c.line("M48 2V20", 0xb8c7d1, 2.2); c.line("M48 11V20", 0xb8c7d1, 4.4)
            // Two rings turned against each other: the waist, and the crossing beams.
            solid("M33 86Q47 52 36 20Q48 15 60 20Q49 52 63 86Q48 90 33 86Z", steel, steelShade, dx: 7, dy: 0)
            c.line("M37 77Q50 62 52 50Q54 32 58 21M59 77Q46 62 44 50Q42 32 38 21M46 87Q58 72 53.5 58M50 87Q38 72 42.5 58M42.5 44Q45 28 50 18.5M53.5 44Q51 28 46 18.5", 0xc9d3fb, 1.8)
            c.line("M36.5 78Q48 81.5 59.5 78M40.5 67Q48 69.5 55.5 67M42.7 56Q48 57.8 53.3 56M42.8 45Q48 46.8 53.2 45M41 34Q48 36.5 55 34", glow, 2)
            c.oval(48, 20, 12.2, 3.6, 0x4a569f); c.oval(48, 19, 12.2, 3.4, glow)

        case .sophia:
            let brick: UInt32 = 0xc46a4c, brickShade: UInt32 = 0x964a34, dome: UInt32 = 0x43a17f, domeShade: UInt32 = 0x2d7a5e, cream: UInt32 = 0xf1dcb8, pane: UInt32 = 0x4a2a22
            c.box(6, 84, 84, 4.5, 1.5, 0x9b8b7d)
            solid("M10 56H86V85H10Z", brick, brickShade, dx: 9, dy: 0)
            // A tent roof on each side, the great onion dome between.
            for x in [19, 77] as [CGFloat] {
                solid("M\(x - 9) 48H\(x + 9)V60H\(x - 9)Z", brick, brickShade, dx: 4, dy: 0)
                solid("M\(x) 26L\(x + 10) 49H\(x - 10)Z", dome, domeShade, dx: 5, dy: 0)
                ball(x, 25, 3.2, dome, domeShade); c.line("M\(x) 22V15M\(x - 2.5) 18H\(x + 2.5)", Self.goldShade, 1.6)
                c.box(x - 2.5, 51, 5, 7, 2.4, pane)
            }
            solid("M31 40H65V60H31Z", brick, brickShade, dx: 7, dy: 0)
            for x in [35, 42.3, 49.6, 56.8] as [CGFloat] { c.box(x, 44, 4.4, 11, 2.2, pane) }
            c.line("M31 41.5H65M31 58H65", cream, 2)
            solid("M48 11Q50 17 60 23Q70 31 63 40H33Q26 31 36 23Q46 17 48 11Z", dome, domeShade, dx: 8, dy: 0)
            c.line("M48 12V3M44.5 6.5H51.5", Self.goldShade, 2)
            solid("M34 85V68Q34 58 48 56Q62 58 62 68V85Z", brick, brickShade, dx: 6, dy: 0); c.line("M34 85V68Q34 58 48 56Q62 58 62 68V85", cream, 2)
            c.shape("M42 85V73Q42 66 48 66Q54 66 54 73V85Z", pane)
            for x in [15, 24, 66, 76] as [CGFloat] { c.box(x, 65, 5.5, 12, 2.7, pane) }

        default: break
        }
    }
}
