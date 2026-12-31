import SwiftUI

/// Explore's heritage sites and city sights: the second set.
extension ExploreArt {
    func drawHeritage(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let grey: UInt32 = 0x6d7c87, greyShade: UInt32 = 0x4f5c66, wall: UInt32 = 0xf6f1e6, wallShade: UInt32 = 0xd7cfbd
        let wood: UInt32 = 0xb0733f, woodShade: UInt32 = 0x85522a, dark: UInt32 = 0x4a3326
        /// A roof with upturned eaves: its ridge from x - top to x + top, its eaves out to x + half.
        func roof(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, top: CGFloat, half: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - top) \(y)H\(x + top)Q\(x + top + 3) \(y + h * 0.7) \(x + half) \(y + h * 0.82)Q\(x) \(y + h * 1.25) \(x - half) \(y + h * 0.82)Q\(x - top - 3) \(y + h * 0.7) \(x - top) \(y)Z", lit, shade, dx: half * 0.2)
        }

        switch self {
        case .longmen:
            let rock: UInt32 = 0xc9b08c, rockShade: UInt32 = 0xa28a68, stone: UInt32 = 0xe9d9bb, stoneShade: UInt32 = 0xc3ae88, hollow: UInt32 = 0x7d684c
            solid("M3 88V30Q10 12 30 14Q50 4 70 13Q90 14 93 32V88Z", rock, rockShade, dx: 7, dy: 0)
            c.shape("M20 84V42Q20 18 48 18Q76 18 76 42V84Z", hollow)
            for (x, y) in [(11, 38), (12, 56), (85, 38), (84.5, 56)] as [(CGFloat, CGFloat)] { c.box(x - 4, y - 7, 8, 14, 4, hollow); c.dot(x, y - 2, 2, stone); c.box(x - 2.4, y, 4.8, 6, 2, stone) }
            // The great Buddha between two disciples.
            for x in [28, 68] as [CGFloat] { solid("M\(x - 6) 84V58Q\(x) 50 \(x + 6) 58V84Z", stone, stoneShade, dx: 3); ball(x, 49, 5, stone, stoneShade) }
            c.oval(48, 38, 15, 18, 0xa28a68)
            solid("M31 84Q30 62 40 55H56Q66 62 65 84Z", stone, stoneShade, dx: 6)
            solid("M39 37Q39 27 48 27Q57 27 57 37Q57 51 48 52Q39 51 39 37Z", stone, stoneShade, dx: 4); ball(48, 25, 5, stone, stoneShade)
            c.line("M43 39.500H46M50 39.500H53M45.5 46Q48 47.5 50.5 46", hollow, 1.5)
            c.line("M40 62Q48 70 56 62M37 70Q48 79 59 70", stoneShade, 1.8)
            c.box(4, 83, 88, 6, 2, 0xb69d78)

        case .shaolin:
            c.box(4, 82, 88, 6, 1.5, Self.marbleShade); c.box(4, 82, 88, 3.4, 1.4, Self.marble)
            solid("M12 54H84V82H12Z", Self.red, Self.redShade, dx: 9, dy: 0)
            for x in [27, 69] as [CGFloat] { c.dot(x, 68, 7.5, wall); c.dot(x, 68, 5.6, dark); c.line("M\(x) 62V74M\(x - 6) 68H\(x + 6)", wall, 1.2) }
            c.shape("M39 82V69Q39 60 48 60Q57 60 57 69V82Z", dark); c.line("M48 62V82", Self.gold, 1.4)
            roof(48, 32, 22, top: 27, half: 46, 0x5b8f6a, 0x3f6e4e)
            c.line("M21 31.500H75", 0x3f6e4e, 4); c.line("M21 31V25M75 31V25", 0x3f6e4e, 3.4)
            c.box(34, 41, 28, 10, 1.5, 0x20385e); c.line("M39.5 46H42.500M46.5 46H49.500M53.5 46H56.5", Self.gold, 3.6)
            for x in [6, 90] as [CGFloat] { c.line("M\(x) 84V58", Self.bark, 3.5); ball(x, 50, 6, Self.pine, Self.pineShade); ball(x, 41, 4.4, Self.pine, Self.pineShade) }

        case .anjiBridge:
            let stone: UInt32 = 0xd9cdb6, stoneShade: UInt32 = 0xb0a288
            solid("M0 78Q24 74 48 76Q72 74 96 78V86Q48 92 0 86Z", 0x63bfe6, 0x3e9fca, dx: 3, dy: 2)
            // One long, low arch, and two small ones at each end that let floods through.
            solid("M0 58Q48 40 96 58V82H86Q48 48 10 82H0Z", stone, stoneShade, dx: 4, dy: 0)
            for (x, y, r) in [(9.5, 66, 4.6), (21, 60.5, 3.4), (86.5, 66, 4.6), (75, 60.5, 3.4)] as [(CGFloat, CGFloat, CGFloat)] { c.shape("M\(x - r) \(y + r)V\(y)Q\(x - r) \(y - r) \(x) \(y - r)Q\(x + r) \(y - r) \(x + r) \(y)V\(y + r)Z", 0x6f8fa0) }
            c.line("M12 82Q48 50.5 84 82", stoneShade, 2)
            c.line("M0 56Q48 38 96 56", stone, 3); c.line("M1 48Q48 30 95 48", stone, 2.6)
            for (x, y) in [(3, 54), (14, 50.5), (25, 48), (36.5, 46.5), (48, 46), (59.5, 46.5), (71, 48), (82, 50.5), (93, 54)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y)V\(y - 8)", stoneShade, 2.6); c.dot(x, y - 9, 2, stone) }
            c.line("M34 83H46M54 85H68", 0xc6ebfa, 2)

        case .nanshanGuanyin:
            let robe: UInt32 = 0xf8f7f2, robeShade: UInt32 = 0xcfd6d8
            solid("M0 82Q24 76 48 79Q72 76 96 82Q90 90 48 90Q6 90 0 82Z", 0x58bde4, 0x3699c6, dx: 3, dy: 2)
            c.oval(48, 81, 25, 5, 0xb6a584); c.oval(48, 79, 25, 5, 0xd9caab)
            for (x, t) in [(30, -58), (36, -32), (42, -12), (54, 12), (60, 32), (66, 58)] as [(CGFloat, Double)] { c.about(x, 75, turn: t).oval(x, 73, 4.6, 8, 0xf4a9bd) }
            solid("M34 76Q31 48 38 32Q48 24 58 32Q65 48 62 76Q48 81 34 76Z", robe, robeShade, dx: 6)
            c.line("M41 44Q48 54 46 76M55 44Q50 58 54 76M38 58Q40 68 39 76", robeShade, 1.8)
            solid("M36 40Q29 48 33 58L44 50L42 40Z", robe, robeShade, dx: 3); solid("M60 40Q67 48 63 58L52 50L54 40Z", robe, robeShade, dx: 3)
            c.oval(48, 17, 13.5, 14, Self.goldShade); c.oval(48, 17, 11.5, 12, 0xffe6a0)
            solid("M38 32Q35 12 48 9Q61 12 58 32Q48 37 38 32Z", robe, robeShade, dx: 4)
            c.oval(48, 21, 6.4, 8, 0xf1e3cf); c.shape("M41.5 16Q42 7 48 4Q54 7 54.5 16Q48 12.5 41.5 16Z", Self.gold)
            c.line("M44.5 21.500H46.500M49.5 21.500H51.500M46.5 26H49.5", 0x8a7462, 1.2); c.dot(48, 46, 3, Self.gold)

        case .mukdenPalace:
            let tile: UInt32 = 0xf4b932, tileShade: UInt32 = 0xcf8d1d, edge: UInt32 = 0x2f9468
            c.box(6, 82, 84, 6.5, 1.5, Self.marbleShade); c.box(6, 82, 84, 3.6, 1.4, Self.marble); c.box(14, 77, 68, 6, 1.5, Self.marbleShade); c.box(14, 77, 68, 3.4, 1.4, Self.marble)
            c.shape("M40 77H56L59 88H37Z", Self.marbleShade); c.line("M40 80.500H56M39 84.500H57", Self.marble, 1.6)
            solid("M20 56H76V77H20Z", Self.red, Self.redShade, dx: 10, dy: 0)
            c.box(41, 60, 14, 17, 1, 0x6e1f1a); c.line("M26 60V76M34 60V76M62 60V76M70 60V76", Self.gold, 2.2)
            // Two golden dragons climb the front pillars.
            c.line("M37 77Q34 73 37.5 70Q41 67 37.5 63.500Q35 61 38 58M59 77Q62 73 58.5 70Q55 67 58.5 63.500Q61 61 58 58", Self.gold, 2.6)
            roof(48, 42, 17, top: 24, half: 42, tile, tileShade); c.line("M7.5 56Q48 63.5 88.5 56", edge, 2.8)
            solid("M31 34H65V43H31Z", Self.red, Self.redShade, dx: 7, dy: 0); c.line("M36 38.500H60", 0x274f9e, 3)
            solid("M48 10Q45 22 18 33Q48 40 78 33Q51 22 48 10Z", tile, tileShade, dx: 8); c.line("M19 33.200Q48 40 77 33.2", edge, 2.6)
            c.line("M47 14Q42 26 34 34.500M49 14Q54 26 62 34.500M48 14V36", tileShade, 1.6); ball(48, 9, 4.4, Self.gold, Self.goldShade)

        case .westernXia:
            let earth: UInt32 = 0xddb37a, earthShade: UInt32 = 0xb68a52
            solid("M2 60L20 34L32 44L52 26L70 42L80 34L95 60Z", 0x9aa9ad, 0x7a8a90, dx: 6, dy: 0)
            solid("M0 88Q4 62 48 60Q92 62 96 88Z", 0xe8cb95, 0xcaa868, dx: 5, dy: 0)
            solid("M22 80Q26 46 46 27Q48 25 50 27Q70 46 74 80Q48 87 22 80Z", earth, earthShade, dx: 11, dy: 0)
            c.line("M26 68Q48 74 70 68M31 55Q48 60 65 55M37 43Q48 47 59 43", earthShade, 2)
            c.line("M40 50L38 56M52 63L54 69M45 36L44 40M34 72L33 77M58 50L60 54", earthShade, 1.8)
            for (x, w) in [(9, 12), (87, 12)] as [(CGFloat, CGFloat)] { solid("M\(x - w / 2) 84L\(x - w / 3) 68H\(x + w / 3)L\(x + w / 2) 84Z", earth, earthShade, dx: 3, dy: 0) }

        case .confuciusTemple:
            let tile: UInt32 = 0xf4b932, tileShade: UInt32 = 0xcf8d1d
            for (x, y) in [(3, 83), (9, 78)] as [(CGFloat, CGFloat)] { c.box(x, y, 96 - 2 * x, 5.5, 1.5, Self.marbleShade); c.box(x, y, 96 - 2 * x, 3.2, 1.4, Self.marble) }
            solid("M15 58H81V78H15Z", 0x9c3b2c, 0x74281d, dx: 9, dy: 0)
            // Its front pillars are white stone, carved with dragons.
            for x in [16, 28, 40, 52, 64, 76] as [CGFloat] { c.box(x - 0.5, 58, 5, 20, 1.4, wallShade); c.box(x - 0.5, 58, 3.4, 20, 1.4, wall); c.line("M\(x + 0.4) 62L\(x + 2.6) 65L\(x + 0.4) 68L\(x + 2.6) 71L\(x + 0.4) 74", 0xb3aa95, 1) }
            roof(48, 45, 15, top: 27, half: 45, tile, tileShade)
            solid("M27 38H69V46H27Z", 0x9c3b2c, 0x74281d, dx: 7, dy: 0); c.box(43, 36.5, 10, 10, 1, 0x20385e); c.line("M48 39V44.5", Self.gold, 2.4)
            roof(48, 18, 21, top: 22, half: 38, tile, tileShade); c.line("M26 17.500H70", tileShade, 4); c.line("M26 17V11M70 17V11", tileShade, 3.6)
            c.line("M40 22L37 35M48 22V37M56 22L59 35", tileShade, 1.6)

        case .yingxianPagoda:
            c.box(18, 83, 60, 5.5, 1.5, 0xa99c86); c.box(18, 83, 60, 3, 1.4, 0xcbbfa8)
            for (y, w, h) in [(83, 25, 14), (66, 21.5, 11.5), (52, 18.5, 11), (38.5, 15.5, 10.5)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(48 - w) \(y - h)H\(48 + w)V\(y)H\(48 - w)Z", wood, woodShade, dx: w * 0.3, dy: 0)
                c.box(44, y - h + 3, 8, h - 3, 1, dark); c.line("M\(48 - w + 5) \(y - h + 4)V\(y - 1)M\(48 + w - 5) \(y - h + 4)V\(y - 1)", 0xd9a066, 1.8)
                roof(48, y - h - 5.5, 7, top: w - 3, half: w + 8, grey, greyShade)
            }
            solid("M48 13Q44 21 30 27Q48 32 66 27Q52 21 48 13Z", grey, greyShade)
            c.line("M48 14V2", Self.goldShade, 2.4); ball(48, 10, 2.8, Self.gold, Self.goldShade); c.dot(48, 5, 1.8, Self.gold)

        case .hangingTemple:
            let cliff: UInt32 = 0xc7a67c, cliffShade: UInt32 = 0x9d7d57
            solid("M2 88V22Q12 6 34 9Q58 2 78 10Q94 16 94 34V88Z", cliff, cliffShade, dx: 6, dy: 0)
            c.line("M12 24Q30 18 44 22M56 14Q74 16 86 28M8 76Q26 82 44 78M60 80Q76 84 90 74", cliffShade, 2.2)
            // Halls on thin posts, let into the rock.
            c.line("M16 62V80M26 62V83M36 62V79M58 54V78M70 54V82M81 54V76", dark, 1.8)
            for (x, y, w) in [(9, 48, 32), (54, 40, 32)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) \(y)H\(x + w)V\(y + 13)H\(x)Z", Self.red, Self.redShade, dx: 5, dy: 0); c.box(x - 2, y + 11.5, w + 4, 3.4, 1, woodShade)
                c.line("M\(x + 6) \(y + 3)V\(y + 10)M\(x + 13) \(y + 3)V\(y + 10)M\(x + 20) \(y + 3)V\(y + 10)M\(x + 27) \(y + 3)V\(y + 10)", dark, 3)
                roof(x + w / 2, y - 9, 10, top: w * 0.3, half: w * 0.62, 0x5b8f6a, 0x3f6e4e)
                solid("M\(x + 7) \(y - 17)H\(x + w - 7)V\(y - 8)H\(x + 7)Z", Self.red, Self.redShade, dx: 3, dy: 0); c.line("M\(x + 12) \(y - 14)V\(y - 9)M\(x + w - 12) \(y - 14)V\(y - 9)", dark, 2.6)
                roof(x + w / 2, y - 26, 10, top: w * 0.2, half: w * 0.45, 0x5b8f6a, 0x3f6e4e)
            }
            c.line("M41 60L54 53", woodShade, 3.4); c.line("M41 55L54 48", wood, 1.8)

        case .tianjinEye:
            let rim: UInt32 = 0xf2f6f8, steel: UInt32 = 0x8fb0c2, steelShade: UInt32 = 0x6b8da0
            c.line("M48 42L30 80M48 42L66 80", steelShade, 6); c.line("M47 42L29 80M47 42L65 80", 0xc5d9e3, 3.6)
            for a in stride(from: 0.0, to: 180, by: 22.5) { c.about(48, 42, turn: a).line("M48 6V78", 0xb4cad6, 1.1) }
            for (width, hex) in [(4.4, steel), (1.8, rim)] as [(CGFloat, UInt32)] { c.stroke(Path(ellipseIn: CGRect(x: 12, y: 6, width: 72, height: 72)), with: .color(Color(hex: hex)), lineWidth: width) }
            for i in 0..<16 {
                let a = Double(i) * .pi / 8, x = 48 + 36 * CGFloat(cos(a)), y = 42 + 36 * CGFloat(sin(a))
                c.oval(x, y, 3.6, 3.2, i % 2 == 0 ? Self.red : 0x1cb0f6); c.oval(x - 0.6, y - 0.8, 1.8, 1.4, 0xffffff)
            }
            ball(48, 42, 5, 0xffffff, steel)
            solid("M0 74H96V81H0Z", 0xdfe7eb, 0xaebdc6, dx: 0, dy: 3); c.line("M10 81V86M34 81V86M62 81V86M86 81V86", 0xaebdc6, 5)
            solid("M0 85H96V89H0Z", 0x63bfe6, 0x3e9fca, dx: 0, dy: 1.5)

        case .lijiang:
            solid("M12 40L34 12Q37 8 40 12L52 28L60 20Q63 17 66 20L88 44Z", 0x8fa9c4, 0x6d88a6, dx: 7, dy: 0)
            c.shape("M34 12Q37 8 40 12L46 20L41 24L37 19L32 24L27 21Z", 0xffffff); c.shape("M60 20Q63 17 66 20L71 26L66 27L62 24L56 25Z", 0xffffff)
            for (x, y, w) in [(4, 46, 34), (56, 44, 36)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x + 3) \(y)H\(x + w - 3)V80H\(x + 3)Z", wall, wallShade, dx: 5, dy: 0)
                c.box(x + 3, y + 1, w - 6, 14, 1, wood); c.line("M\(x + 10) \(y + 4)V\(y + 13)M\(x + 17) \(y + 4)V\(y + 13)M\(x + 24) \(y + 4)V\(y + 13)", dark, 3)
                c.box(x + w / 2 - 5, y + 20, 10, 80 - y - 20, 1, woodShade)
                roof(x + w / 2, y - 11, 13, top: w * 0.36, half: w * 0.58, grey, greyShade)
                c.oval(x + 7, y + 19, 2.6, 3.2, Self.red); c.oval(x + w - 7, y + 19, 2.6, 3.2, Self.red)
            }
            solid("M0 80H96V88H0Z", 0x63bfe6, 0x3e9fca, dx: 0, dy: 3)
            solid("M22 82Q48 56 74 82H64Q48 68 32 82Z", 0xd9cdb6, 0xb0a288, dx: 3, dy: 1); c.line("M24 77Q48 54 72 77", 0xb0a288, 2)
            c.line("M12 85H22M76 85H86", 0xc6ebfa, 1.8)

        case .victoriaHarbour:
            let glass: UInt32 = 0x7fa8d6, glassShade: UInt32 = 0x5b83b4, sail: UInt32 = 0xd9483b
            solid("M0 62Q14 34 34 40Q56 24 74 38Q90 40 96 62Z", 0x7cb98a, 0x5a9670, dx: 5, dy: 0)
            for (x, y, w, lit) in [(4, 42, 9, true), (15, 32, 9, false), (26, 22, 10, true), (62, 12, 11, false), (75, 30, 9, true), (86, 40, 8, false)] as [(CGFloat, CGFloat, CGFloat, Bool)] {
                solid("M\(x) \(y)H\(x + w)V72H\(x)Z", lit ? 0xf0f4f7 : glass, lit ? 0xc4d0d8 : glassShade, dx: 3, dy: 0)
                for r in stride(from: y + 5, to: 68, by: 6) { c.line("M\(x + 2.6) \(r)H\(x + w - 3.6)", lit ? glass : 0xdcecfa, 1.8) }
            }
            c.shape("M62 12L67.5 3L73 12Z", glassShade)
            solid("M0 70H96V84Q48 92 0 84Z", 0x4fb4de, 0x2f8fbd, dx: 0, dy: 4)
            // A junk with battened sails.
            solid("M46 30Q62 44 58 68H36Q34 46 46 30Z", sail, 0xad3228, dx: 4); c.line("M40 42H54M37 50.500H58M36 59H59", 0x8c231b, 1.6)
            solid("M30 44Q24 56 24 68H34V46Z", sail, 0xad3228, dx: 2); c.line("M27 54H34M25 61H34", 0x8c231b, 1.4)
            solid("M16 70L22 81H62L70 66L58 71H24Z", 0x9a5d34, 0x71401f, dx: 4)
            c.line("M8 85H18M70 84H86", 0xc6ebfa, 2)

        case .saintPaul:
            let stone: UInt32 = 0xe9d8b4, stoneShade: UInt32 = 0xc2ab7f, gap: UInt32 = 0x9ec9e2
            for (i, y) in [84.5, 80.5, 76.5].enumerated() as EnumeratedSequence<[CGFloat]> { let x = 4 + CGFloat(i) * 5; c.box(x, y, 96 - 2 * x, 4.4, 1, 0xb5a88f); c.box(x, y, 96 - 2 * x, 2.6, 1, 0xd8ccb4) }
            solid("M19 52H77V77H19Z", stone, stoneShade, dx: 7, dy: 0); solid("M19 34H77V52H19Z", stone, stoneShade, dx: 7, dy: 0)
            solid("M29 21H67V34H29Z", stone, stoneShade, dx: 5, dy: 0); solid("M34 21L48 9L62 21Z", stone, stoneShade, dx: 4)
            solid("M19 34Q28 32 29 22V34Z", stone, stoneShade, dx: 1); solid("M77 34Q68 32 67 22V34Z", stoneShade, stoneShade, dx: 1)
            c.line("M17 52H79M17 34.500H79M28 21.500H68M17 76H79", stoneShade, 2.6)
            // Only the front stands: the sky shows through its doors and windows.
            for x in [27, 48, 69] as [CGFloat] { let h: CGFloat = x == 48 ? 18 : 14; c.shape("M\(x - 5) 76V\(80 - h)Q\(x) \(74 - h) \(x + 5) \(80 - h)V76Z", gap) }
            for x in [27, 48, 69] as [CGFloat] { c.box(x - 3.6, 38.5, 7.2, 10.5, 3.4, gap) }
            c.line("M20.5 37V50M34.5 37V50M41 37V50M55 37V50M61.5 37V50M75.5 37V50M20.5 55V74M35 55V74M40 55V74M56 55V74M61 55V74M75.5 55V74", Self.marble, 2)
            c.box(44.8, 24, 6.4, 8, 3, 0x8a7a58); c.dot(48, 17, 2, 0x8a7a58); c.line("M48 9V1M45 4H51", 0x8a7a58, 1.8)

        case .goosePagoda:
            let brick: UInt32 = 0xdcb176, brickShade: UInt32 = 0xb38449
            c.box(14, 83, 68, 5.5, 1.5, 0xa99c86); c.box(14, 83, 68, 3.2, 1.4, 0xd0c4ac)
            for i in 0..<7 {
                let y = 83 - CGFloat(i) * 10, w = 25 - CGFloat(i) * 2.7
                solid("M\(48 - w) \(y)L\(48 - w + 1.6) \(y - 8)H\(48 + w - 1.6)L\(48 + w) \(y)Z", brick, brickShade, dx: w * 0.35, dy: 0)
                c.box(48 - w - 0.4, y - 10.2, 2 * w + 0.8, 2.8, 0.8, brickShade); c.box(48 - w - 0.4, y - 10.2, 2 * w * 0.7, 1.6, 0.8, 0xeccb98)
                c.box(45, y - 6.6, 6, 6.6, 2.8, dark)
                if i < 5 { c.line("M\(48 - w * 0.55) \(y - 6.5)V\(y - 0.5)M\(48 + w * 0.5) \(y - 6.5)V\(y - 0.5)", brickShade, 1.4) }
            }
            solid("M48 5L38 13H58Z", brick, brickShade, dx: 3); c.line("M48 7V1.5", Self.goldShade, 2.6)
            for x in [9, 87] as [CGFloat] { c.line("M\(x) 87V74", Self.bark, 3); ball(x, 69, 7, Self.leaf, Self.leafShade) }

        case .fenghuang:
            solid("M0 60Q18 30 44 40Q70 24 96 58Z", 0x7cb98a, 0x5a9670, dx: 5, dy: 0)
            solid("M0 78H96V86Q48 91 0 86Z", 0x4fb79a, 0x35957c, dx: 0, dy: 3)
            // Houses over the river, on stilts.
            c.line("M9 62V82M18 62V84M27 62V82M39 58V83M48 58V85M57 58V83M69 62V82M78 62V84M87 62V82", dark, 2)
            for (x, y, w) in [(5, 45, 26), (65, 45, 26), (34, 38, 28)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) \(y)H\(x + w)V\(y + 19)H\(x)Z", wood, woodShade, dx: 4, dy: 0); c.box(x - 2, y + 17, w + 4, 3.4, 1, woodShade)
                c.line("M\(x + 5.5) \(y + 4)V\(y + 13)M\(x + w / 2) \(y + 4)V\(y + 13)M\(x + w - 6) \(y + 4)V\(y + 13)", 0xffdf94, 4)
                roof(x + w / 2, y - 11, 13, top: w * 0.32, half: w * 0.66, grey, greyShade)
            }
            for x in [6, 32.5, 62.5, 90] as [CGFloat] { c.oval(x, 66, 2.8, 3.4, Self.red); c.line("M\(x) 69V72", Self.goldShade, 1.2) }
            solid("M36 84L40 88H62L67 83L60 84.500H42Z", 0x8a5a35, 0x5f3b20, dx: 2); c.line("M14 86H26M74 86H86", 0xc9f0e4, 1.6)

        case .iceFestival:
            let ice: UInt32 = 0xc3edfb, iceShade: UInt32 = 0x86c9ea, glow: UInt32 = 0xf7a8d8, violet: UInt32 = 0xa79bf0
            solid("M0 88Q12 78 30 82Q48 76 66 82Q84 78 96 88Z", 0xffffff, 0xd3e4ee, dx: 3, dy: 2)
            solid("M8 82V50H26V82Z", ice, iceShade, dx: 5, dy: 0); solid("M70 82V50H88V82Z", ice, iceShade, dx: 5, dy: 0)
            solid("M17 28L28 50H6Z", violet, 0x7d70d0, dx: 4, dy: 0); solid("M79 28L90 50H68Z", violet, 0x7d70d0, dx: 4, dy: 0)
            solid("M24 82V58H72V82Z", ice, iceShade, dx: 7, dy: 0)
            for x in [24, 34, 44, 54, 64] as [CGFloat] { c.box(x, 53, 6.5, 7, 0.8, 0xe2f8ff) }
            solid("M36 60V32H60V60Z", ice, iceShade, dx: 6, dy: 0); solid("M48 4L63 32H33Z", glow, 0xd678b4, dx: 5, dy: 0)
            c.shape("M40 82V70Q40 62 48 62Q56 62 56 70V82Z", 0xffe08a); c.box(44, 38, 8, 12, 4, 0xffe08a); c.box(13.5, 58, 7, 10, 3.5, glow); c.box(75.5, 58, 7, 10, 3.5, glow)
            c.line("M9 74H25M71 74H87M37 54H59", 0xffffff, 1.6); c.dot(48, 4, 2.4, 0xffffff)
            for (x, y) in [(6, 18), (30, 12), (68, 14), (90, 20), (24, 40), (74, 42)] as [(CGFloat, CGFloat)] { c.line("M\(x - 2.6) \(y)H\(x + 2.6)M\(x) \(y - 2.6)V\(y + 2.6)", 0x9ad6f0, 1.4) }

        case .hongcun:
            solid("M4 44Q22 16 42 32Q62 10 92 44Z", 0x9cc3ae, 0x7aa48e, dx: 6, dy: 0)
            // White walls whose gables step up past the roofs, over the pond.
            for (x, y, w) in [(6, 40, 26), (64, 40, 26), (33, 32, 30)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) \(y + 8)H\(x + 5)V\(y + 3)H\(x + 10)V\(y - 2)H\(x + w - 10)V\(y + 3)H\(x + w - 5)V\(y + 8)H\(x + w)V72H\(x)Z", 0xfbfaf6, 0xd9d8d0, dx: 4, dy: 0)
                c.line("M\(x - 1) \(y + 7.5)H\(x + 5.5)M\(x + 4.5) \(y + 2.5)H\(x + 10.5)M\(x + 9.5) \(y - 2.5)H\(x + w - 9.5)M\(x + w - 10.5) \(y + 2.5)H\(x + w - 4.5)M\(x + w - 5.5) \(y + 7.5)H\(x + w + 1)", greyShade, 3)
                c.box(x + w / 2 - 4, 60, 8, 12, 1, 0x4d4742); c.box(x + w / 2 - 6, 57, 12, 2.8, 1, greyShade)
                c.box(x + 5, y + 14, 4.4, 5, 0.8, greyShade); c.box(x + w - 10, y + 14, 4.4, 5, 0.8, greyShade)
            }
            solid("M0 72H96V84Q48 93 0 84Z", 0x7cc6d8, 0x55a6bc, dx: 0, dy: 3)
            c.box(8, 73, 22, 6, 1, 0xb7e0ea); c.box(35, 73, 26, 8, 1, 0xb7e0ea); c.box(66, 73, 22, 6, 1, 0xb7e0ea)
            for (x, y) in [(22, 83), (30, 85), (68, 84)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4.4, 1.8, Self.leaf) }
            c.dot(26, 81.5, 2, 0xf4a9bd); c.dot(71, 81, 2, 0xf4a9bd)

        default: break
        }
    }
}
