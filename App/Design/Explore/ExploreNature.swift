import SwiftUI

/// Explore's landscapes.
extension ExploreArt {
    func drawNature(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let foam: UInt32 = 0xf2fbff, foamShade: UInt32 = 0xc4e4f2

        switch self {
        case .jiuzhaigou:
            let pool: UInt32 = 0x35c3cf, poolShade: UInt32 = 0x1d97ad, amber: UInt32 = 0xf2a33a, amberShade: UInt32 = 0xcf7a22, moss: UInt32 = 0x86a35c, mossShade: UInt32 = 0x647f42
            solid("M10 50L30 16Q33 12 36 16L46 30L58 12Q61 8 64 12L88 50Z", 0x8fb3a8, 0x6b9389, dx: 9, dy: 0)
            c.shape("M30 16Q33 12 36 16L41 23L36 26L32 22L26 23Z", 0xf7fafa); c.shape("M58 12Q61 8 64 12L70 21.5L65 20L60 25L52 21Z", 0xf7fafa)
            for (x, y, r, warm) in [(12, 44, 9, true), (26, 38, 9, false), (40, 40, 8, true), (55, 38, 9, false), (69, 38, 9, true), (84, 44, 9, false)] as [(CGFloat, CGFloat, CGFloat, Bool)] {
                ball(x, y, r, warm ? amber : Self.leaf, warm ? amberShade : Self.leafShade)
            }
            // Pools one below the other, spilling over.
            for (y, l, r) in [(48, 12, 84), (61, 6, 90), (74, 3, 93)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(l) \(y)H\(r)L\(r + 1) \(y + 13)H\(l - 1)Z", moss, mossShade, dx: 5, dy: 0)
                for i in 0..<4 {
                    let x = l + (r - l) * (0.14 + 0.24 * CGFloat(i))
                    c.line("M\(x - 3) \(y + 3)V\(y + 11)M\(x) \(y + 3)V\(y + 12)M\(x + 3) \(y + 3)V\(y + 11)", i % 2 == 0 ? foam : foamShade, 2.6)
                }
                solid("M\(l) \(y)Q\(l + 6) \(y - 4) 48 \(y - 4)Q\(r - 6) \(y - 4) \(r) \(y)Q\(r - 8) \(y + 4) 48 \(y + 4)Q\(l + 8) \(y + 4) \(l) \(y)Z", pool, poolShade, dx: 3, dy: 2)
            }
            solid("M2 87Q10 83 48 83Q86 83 94 87Q80 90 48 90Q16 90 2 87Z", pool, poolShade, dx: 3, dy: 2)

        case .huangshan:
            let rock: UInt32 = 0xaab4b8, rockShade: UInt32 = 0x7f8b92, far: UInt32 = 0xc3cdd2, farShade: UInt32 = 0xa3b0b7
            solid("M4 86L12 44Q16 36 21 42L30 30Q35 24 39 32L50 86Z", far, farShade, dx: 7, dy: 0)
            solid("M56 84L70 26Q75 16 80 26L91 82Z", far, farShade, dx: 7, dy: 0)
            solid("M22 88L32 58Q36 48 44 52L52 42Q60 36 66 46L78 88Z", rock, rockShade, dx: 10, dy: 0)
            c.line("M40 60L36 74M50 52L46 68M60 54L64 70M72 34L70 48M31 38L29 50", rockShade, 2)
            // The guest-greeting pine: one long arm held out.
            c.line("M58 46Q54 34 57 20", Self.bark, 4); c.line("M56 32Q44 32 30 27M57 26Q66 24 74 25", Self.bark, 2.8)
            for (x, y, w) in [(26, 25, 15), (42, 28, 11), (74, 23, 11), (57, 15, 15), (54, 8.5, 9)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x - w) \(y + 3)Q\(x - w * 0.8) \(y - 4) \(x) \(y - 4.5)Q\(x + w * 0.8) \(y - 4) \(x + w) \(y + 3)Q\(x) \(y + 5) \(x - w) \(y + 3)Z", Self.pine, Self.pineShade, dx: 3, dy: 1.5)
            }
            for (x, y, rx, ry) in [(16, 81, 15, 6), (78, 80, 16, 6.5), (36, 86, 20, 5.5), (62, 87, 22, 5), (24, 87, 20, 4)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.oval(x, y, rx, ry, 0xeaf2f5) }

        case .liRiver:
            let karst: UInt32 = 0x57a87a, karstShade: UInt32 = 0x3a835c, far: UInt32 = 0x93c4b0, farShade: UInt32 = 0x73a895, river: UInt32 = 0x86cfe2, riverShade: UInt32 = 0x5fb0c9
            solid("M4 62Q6 30 14 28Q22 28 25 48Q30 22 40 21Q50 22 53 46Q58 32 66 32Q76 32 80 62Z", far, farShade, dx: 6, dy: 0)
            solid("M1 66Q3 42 12 41Q21 42 24 66Z", karst, karstShade); solid("M56 66Q58 18 74 15Q90 18 94 66Z", karst, karstShade, dx: 8)
            solid("M20 66Q24 46 33 45Q42 46 46 66Z", karst, karstShade)
            solid("M1 65H95V78Q88 90 48 90Q8 90 1 78Z", river, riverShade, dx: 0, dy: 3)
            c.shape("M58 66H93Q90 76 75 79Q61 76 58 66Z", 0x67b3b4)
            c.line("M8 71H22M12 77H26M74 83H86", foam, 1.8)
            // A raft of bamboo, its ends curled, and the boatman.
            c.line("M18 77Q21 81 27 81H56Q62 81 66 76", 0xb98c3e, 4.4); c.line("M18 76Q21 79.4 27 79.4H56Q62 79.4 66 75", 0xe6c06b, 2)
            c.line("M50 50L57 86", 0xb98c3e, 1.8)
            solid("M38 63Q43 59 48 63L49 79H37Z", 0x3f6fae, 0x2d528a, dx: 3); c.line("M46 65L52 62", 0x3f6fae, 3.4)
            c.dot(43, 57, 4, 0xf0c39a); solid("M43 49L53 57.5H33Z", 0xe6c06b, 0xbd9443, dx: 4)

        case .westLake:
            let stone: UInt32 = 0xd8d4c8, stoneShade: UInt32 = 0xb0ab9c, lake: UInt32 = 0x84cde6, lakeShade: UInt32 = 0x5dafcf, wood: UInt32 = 0xb5523c, tile: UInt32 = 0x5c6b70, tileShade: UInt32 = 0x445156
            solid("M1 62Q16 44 34 52Q52 36 72 48Q88 46 95 62Z", 0x8cc09a, 0x6aa27e, dx: 6, dy: 0)
            // Leifeng Pagoda on its hill.
            for (i, w) in ([12, 10.5, 9, 7.5] as [CGFloat]).enumerated() {
                let y = 50 - CGFloat(i) * 9
                c.box(70 - w + 2.5, y - 7, 2 * w - 5, 7, 0.5, wood); c.line("M70 \(y - 5)V\(y - 1)", 0x5f2417, 2.4)
                solid("M\(70 - w + 2) \(y - 9)H\(70 + w - 2)L\(70 + w + 2) \(y - 5)H\(70 - w - 2)Z", tile, tileShade, dx: 4)
            }
            solid("M70 6L77 14.5H63Z", tile, tileShade, dx: 3); c.line("M70 7V2", Self.goldShade, 2)
            solid("M1 62H95V78Q88 90 48 90Q8 90 1 78Z", lake, lakeShade, dx: 0, dy: 3)
            solid("M6 70Q24 52 46 52Q68 52 88 70V74H76Q72 63 64 63Q57 63 55 74H56Q54 60 46 60Q38 60 36 74H37Q35 63 28 63Q20 63 17 74H6Z", stone, stoneShade, dx: 6, dy: 0)
            c.line("M7 67.5Q25 49.5 46 49.5Q67 49.5 87 67.5", stoneShade, 2.4)
            c.line("M22 59.5V54M34 54.5V49M46 53V47M58 54.5V49M70 59.5V54", stoneShade, 2.4)
            c.oval(20, 83, 9, 3, Self.leaf); c.oval(36, 85.5, 8, 2.8, Self.leafShade); c.oval(74, 83, 9, 3, Self.leaf)
            c.shape("M20 82Q13 79 14 74Q18 75 20 78Q18 73 20 70Q22 73 20 78Q22 75 26 74Q27 79 20 82Z", 0xf48fb1)
            // Willow from the bank.
            c.line("M6 62Q7 34 14 22", Self.bark, 3.6)
            for (x, y) in [(3, 52), (8, 58), (13, 54), (18, 59), (23, 53), (28, 46)] as [(CGFloat, CGFloat)] { c.line("M15 20Q\(x) 18 \(x) \(y)", x == 8 || x == 18 ? Self.leafShade : Self.leaf, 3) }
            ball(15, 21, 9, Self.leaf, Self.leafShade)

        case .huangguoshu:
            let cliff: UInt32 = 0x9a8f74, cliffShade: UInt32 = 0x776d55, fall: UInt32 = 0xeaf7fd, fallShade: UInt32 = 0xb4dbee
            solid("M2 86V30Q10 20 26 24Q48 16 70 24Q86 20 94 30V86Z", cliff, cliffShade, dx: 6, dy: 0)
            for (x, y, r) in [(8, 26, 8), (20, 20, 8), (76, 20, 8), (88, 26, 8), (6, 44, 7), (90, 46, 7), (8, 64, 8), (89, 66, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            solid("M18 26Q48 18 78 26V34H18Z", 0x7cc6e2, 0x5aa8c8, dx: 4, dy: 0)
            // A broad curtain, parted in places by the rock.
            c.shape("M17 30Q48 23 79 30L82 82H14Z", fallShade)
            c.line("M22 32L20 80M31 30L30 82M42 29V82M54 29V82M65 30L66 82M74 32L76 80", fall, 6.4)
            c.shape("M35 44Q38 40 40 46L39 58Q36 60 35 54Z", cliffShade); c.shape("M58 38Q61 34 63 40L62 50Q59 52 58 47Z", cliffShade)
            solid("M2 82H94Q92 90 48 90Q4 90 2 82Z", 0x59b7d6, 0x3d94b5, dx: 0, dy: 3)
            for (x, y, r) in [(20, 80, 7), (32, 82, 6), (44, 80, 7), (56, 82, 6), (68, 80, 7), (78, 81, 6)] as [(CGFloat, CGFloat, CGFloat)] { c.dot(x, y, r, foam) }

        case .desert:
            let sand: UInt32 = 0xf0cd86, sandShade: UInt32 = 0xd3a659
            solid("M8 76Q30 40 50 44Q58 50 88 76Z", sand, sandShade, dx: 0, dy: 0)
            c.shape("M50 44Q58 50 88 76H52Q46 58 50 44Z", sandShade)
            solid("M1 88Q18 60 34 62Q46 66 60 88Z", 0xf6d897, sandShade, dx: 0, dy: 0); c.shape("M34 62Q46 66 60 88H34Q30 74 34 62Z", 0xdcb067)
            c.shape("M38 88Q60 68 74 70Q86 74 95 88Z", 0xf6d897); c.shape("M74 70Q86 74 95 88H72Q68 78 74 70Z", 0xdcb067)

        default: break
        }
    }
}
