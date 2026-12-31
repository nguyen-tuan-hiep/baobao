import SwiftUI

/// Explore's bridges, trains, storied pavilions and great statues: the sixth set.
extension ExploreArt {
    func drawSpans(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let steel: UInt32 = 0xc9d3da, steelShade: UInt32 = 0x8fa0ac, water: UInt32 = 0x5fb6d6, foam: UInt32 = 0xc6ebfa, white: UInt32 = 0xffffff, whiteShade: UInt32 = 0xd3dbe0
        let roof: UInt32 = 0x55636f, roofShade: UInt32 = 0x3c4853, rock: UInt32 = 0x8fa58c, rockShade: UInt32 = 0x647c66, bronze: UInt32 = 0xb08a4e, bronzeShade: UInt32 = 0x7f5f30
        func sea(_ y: CGFloat) { c.box(2, y, 92, 88 - y, 2, water); c.line("M7 \(y + 4)H20M40 \(y + 4)H56M74 \(y + 4)H88", foam, 1.6) }
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade)
        }
        /// A red storey with its posts: its middle, top, half its width and height.
        func storey(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ posts: Int = 6) {
            c.box(x - w, y, 2 * w, h, 0.5, 0xf0dcb8); for i in 0..<posts { c.box(x - w + CGFloat(i) * (2 * w - 2.6) / CGFloat(posts - 1), y, 2.6, h, 0.5, Self.red) }; c.box(x - w, y + h - 2.4, 2 * w, 2.4, 0.4, Self.redShade)
        }
        /// Trusses between two heights.
        func truss(_ top: CGFloat, _ foot: CGFloat, step: CGFloat, _ color: UInt32) {
            var d = "M2 \(foot)", up = true; for x in stride(from: 2 + step, through: 94, by: step) { d += "L\(x) \(up ? top : foot)"; up.toggle() }
            c.line(d, color, 1.8); c.line("M2 \(top)H94M2 \(foot)H94", color, 3)
        }

        switch self {
        case .maglev:
            c.box(0, 66, 96, 7, 1, 0x979fa6); c.box(0, 66, 96, 3.5, 1, 0xc9ced1); for x in [16, 68] as [CGFloat] { solid("M\(x - 4) 73H\(x + 16)L\(x + 11) 88H\(x + 1)Z", 0xc9ced1, 0x979fa6) }
            solid("M0 36H56Q80 38 94 58Q95 66 86 67H0Z", white, whiteShade, dx: 3, dy: 3); c.shape("M58 41Q74 43 84 53H64Q58 52 58 41Z", 0x3f6079); for x in [2, 16, 30, 44] as [CGFloat] { c.box(x, 43, 10, 8, 2, 0x3f6079) }
            c.shape("M0 57H90L93 62H0Z", 0xe8742c); c.line("M0 55H88", 0xf6b04e, 1.8); c.line("M4 24H34M14 17H50M46 28H66", 0xb9d6e6, 2.6)

        case .tsingMa:
            sea(76); for x in [22, 68] as [CGFloat] { solid("M\(x) 14H\(x + 6)V84H\(x)Z", steel, steelShade, dx: 2.5, dy: 0); c.box(x - 1.5, 12, 9, 4, 1, steelShade) }
            c.line("M2 52Q16 40 25 16Q48 82 71 16Q80 40 94 52", 0x6f818d, 2.6); c.line("M32 32V58M38 43V58M44 48V58M52 48V58M58 43V58M64 32V58M13 42V58M83 42V58", 0x9db3bf, 1.3)
            c.box(0, 58, 96, 7, 1, steelShade); c.box(0, 58, 96, 3, 1, 0xe6edf1); c.box(34, 54, 8, 4.4, 1.2, 0xd9483b); c.box(52, 54.500, 6, 4, 1.2, 0xf0c04e); c.line("M4 63H92", 0x5b6c78, 1.2)

        case .pearlBridge:
            sea(74); for x in [30, 66] as [CGFloat] { c.line("M\(x - 4) 82L\(x) 12L\(x + 4) 82", steelShade, 4); c.line("M\(x - 4) 82L\(x) 12L\(x + 3) 60", 0xeef3f5, 2.8); for d in [8, 15, 22] as [CGFloat] { c.line("M\(x) \(14 + d * 0.5)L\(x - d) 58M\(x) \(14 + d * 0.5)L\(x + d) 58", 0x9db3bf, 1.4) } }
            c.line("M0 62Q48 54 96 62", steelShade, 6); c.line("M0 60.500Q48 52.500 96 60.500", 0xf4f7f8, 3); for x in [12, 84] as [CGFloat] { c.box(x - 2, 62, 4, 18, 1, steelShade) }
            solid("M2 84Q6 76 16 77Q24 78 26 84Z", Self.leaf, Self.leafShade); c.shape("M46 80H62L58 85H49Z", white); c.shape("M52 80V71L59 80Z", 0xf0a94e)

        case .nanjingBridge:
            sea(76); for x in [16, 72] as [CGFloat] { solid("M\(x) 60H\(x + 8)V84H\(x)Z", 0xd6cbb4, 0xa89b80, dx: 3, dy: 0) }
            truss(44, 58, step: 7.667, 0x5f8f86); c.box(0, 41, 96, 4, 0.5, 0xd6cbb4); c.box(0, 57, 96, 3.4, 0.5, 0x3d6b62)
            // The bridgehead towers and their three red flags.
            for x in [32, 54] as [CGFloat] { solid("M\(x) 20H\(x + 11)V84H\(x)Z", 0xe9dcc3, 0xbfae8c, dx: 4, dy: 0); c.box(x + 3, 28, 4, 9, 1, 0x8fa9b8); c.box(x + 3, 48, 4, 9, 1, 0x8fa9b8); for d in [0, 3, 6] as [CGFloat] { c.shape("M\(x + d) 20V\(7 + d)Q\(x + d + 4) \(3 + d) \(x + d + 7) \(8 + d)V20Z", d == 3 ? 0xb8291f : 0xe0392b) } }

        case .wuhanBridge:
            sea(76); for x in [12, 78] as [CGFloat] { solid("M\(x) 60H\(x + 7)V84H\(x)Z", 0xd6cbb4, 0xa89b80, dx: 3, dy: 0) }
            truss(44, 58, step: 7.667, 0x77909e); c.box(0, 41, 96, 4, 0.5, 0xd6cbb4); c.box(0, 57, 96, 3.4, 0.5, 0x4f6675); c.box(4, 50, 18, 7, 1.5, 0x3f8f5a); c.box(23, 50, 18, 7, 1.5, 0x3f8f5a); for x in [6, 12, 25, 31] as [CGFloat] { c.box(x, 52, 4, 2.6, 0.5, 0xf6d58c) }
            solid("M42 26H56V84H42Z", 0xf0e3c8, 0xc4b290, dx: 5, dy: 0); c.box(46, 32, 6, 7, 1, 0x7c6a48); c.box(46, 48, 6, 7, 1, 0x7c6a48); c.box(39, 22, 20, 5, 1, 0xd6cbb4); eaves(49, 23, 14, 6, 0x4fae93, 0x33806a); c.box(45, 11, 8, 7, 0.5, 0xf0e3c8); eaves(49, 13, 9, 5, 0x4fae93, 0x33806a); c.dot(49, 6.500, 2, Self.gold)

        case .zhanqiao:
            c.box(2, 56, 92, 32, 3, water); c.line("M8 64H20M76 62H90M70 82H88M8 84H18", foam, 1.6); c.shape("M34 88L42 62H56L66 88Z", 0xc9bfa8); c.shape("M50 62H56L66 88H54Z", 0xa89b80); c.line("M36 88L43 63M64 88L55 63", 0xefe6d2, 2.2)
            c.oval(49, 60, 27, 6.500, 0xa89b80); c.oval(49, 58, 27, 6, 0xd9ceb6); storey(49, 42, 18, 15); eaves(49, 43, 27, 8, 0xe5a93a, 0xb87d1f); storey(49, 26, 12, 9, 5)
            solid("M49 5Q52 17 70 23Q49 30 28 23Q46 17 49 5Z", 0xe5a93a, 0xb87d1f); ball(49, 5, 2.8, Self.gold, Self.goldShade); c.line("M18 22Q21 18 24 22Q27 18 30 22M76 34Q79 30 82 34Q85 30 88 34", 0x7f97a5, 1.8)

        case .ironBridge:
            sea(74); for x in [2, 24, 46, 68] as [CGFloat] { c.line("M\(x) 56Q\(x + 12) 24 \(x + 24) 56", 0x5b6c78, 4); c.line("M\(x) 55Q\(x + 12) 23 \(x + 24) 55", 0x8fa0ac, 1.8); c.line("M\(x + 5) 46V56M\(x + 9) 41V56M\(x + 15) 41V56M\(x + 19) 46V56M\(x + 5) 46L\(x + 9) 56L\(x + 12) 40L\(x + 15) 56L\(x + 19) 46", 0x6f818d, 1.4) }
            c.box(0, 55, 96, 6, 1, 0x5b6c78); c.box(0, 55, 96, 2.6, 1, 0x9fb0bb); for x in [22, 44, 66] as [CGFloat] { solid("M\(x) 61H\(x + 8)L\(x + 9) 82H\(x - 1)Z", 0xd6cbb4, 0xa89b80, dx: 3, dy: 0) }
            solid("M0 88V66Q8 62 12 72L16 88Z", 0xc9a566, 0x9c7a40, dx: 3); solid("M96 88V66Q88 62 84 72L80 88Z", 0xc9a566, 0x9c7a40, dx: 2)

        case .anshun:
            sea(74); solid("M2 58H94V68H86Q84 80 74 80Q64 80 62 68Q60 80 48 80Q36 80 34 68Q32 80 22 80Q12 80 10 68H2Z", 0xd9cdb4, 0xa89b80, dx: 0, dy: 4); for x in [22, 48, 74] as [CGFloat] { c.shape("M\(x - 9) 80Q\(x - 9) 66 \(x) 66Q\(x + 9) 66 \(x + 9) 80Z", 0x3d8fae) }
            storey(48, 44, 42, 14, 12); eaves(48, 45, 47, 7, roof, roofShade); storey(48, 30, 22, 9, 7); eaves(48, 31, 30, 7, roof, roofShade); storey(48, 17, 12, 8, 5); eaves(48, 19, 20, 9, roof, roofShade)
            for x in [14, 82] as [CGFloat] { c.box(x - 6, 32, 12, 7, 0.5, 0xf0dcb8); eaves(x, 34, 11, 7, roof, roofShade) }; for x in [18, 33, 48, 63, 78] as [CGFloat] { c.oval(x, 50, 2.2, 2.6, 0xf0a030) }

        case .huajiang:
            solid("M0 88V46Q10 42 16 50L30 88Z", rock, rockShade, dx: 5, dy: 0); solid("M96 88V46Q86 42 80 50L66 88Z", rock, rockShade, dx: 4, dy: 0); c.shape("M28 88Q48 80 68 88Z", water); c.oval(48, 76, 17, 3, 0xeaf3f5); c.oval(38, 68, 10, 2.4, 0xeaf3f5)
            for x in [17, 74] as [CGFloat] { c.line("M\(x) 52V9M\(x + 5) 52V9M\(x) 18H\(x + 5)M\(x) 30H\(x + 5)", 0xd9603f, 2.8) }
            c.line("M0 36L19 10Q48 58 77 10L96 36", 0x5b6c78, 2.4); c.line("M28 23V42M35 30V42M42 33V42M54 33V42M61 30V42M68 23V42M8 26V42M88 26V42", 0x9db3bf, 1.3); c.box(0, 42, 96, 5, 1, 0xb8502f); c.box(0, 42, 96, 2, 1, 0xf0a184)
            for (x, y) in [(6, 60), (14, 72), (88, 62), (82, 74)] as [(CGFloat, CGFloat)] { ball(x, y, 4.5, Self.leaf, Self.leafShade) }

        case .glassBridge:
            for (x, w) in [(0, 24), (74, 22)] as [(CGFloat, CGFloat)] { solid("M\(x) 88V34Q\(x + w / 2) 26 \(x + w) 34L\(x + w - 3) 58L\(x + w) 88Z", 0xd49a6a, 0xa86d48, dx: 5, dy: 0); for d in [3, 11, 19] as [CGFloat] { ball(x + d, 33, 5, Self.leaf, Self.leafShade) }; c.line("M\(x + 5) 52H\(x + 12)M\(x + 9) 70H\(x + 17)", 0xa86d48, 1.8) }
            for x in [21, 71] as [CGFloat] { c.line("M\(x) 44L\(x + 2) 14L\(x + 4) 44", white, 3) }; c.line("M4 32L23 15Q48 50 73 15L92 32", 0x8fa0ac, 2); c.line("M30 26V42M37 31V42M59 31V42M66 26V42", 0xaebcc6, 1.2)
            c.box(18, 42, 60, 7, 1.5, 0x5fa9c9); c.box(18, 42, 60, 4, 1.5, 0xbfe9f7); c.line("M26 43V48M34 43V48M42 43V48M50 43V48M58 43V48M66 43V48", white, 1.4)
            for (x, h) in [(37, 0xd9483b), (46, 0xf0c04e), (56, 0x3f8ecb)] as [(CGFloat, UInt32)] { c.box(x - 1.8, 36, 3.6, 6.500, 1.5, h); c.dot(x, 34, 2, 0xf3d5ae) }; c.oval(48, 82, 26, 5, 0xe3eef2); c.oval(40, 74, 12, 3.2, 0xe3eef2)

        case .gorgesDam:
            solid("M0 50Q16 24 32 42Q50 20 66 40Q82 26 96 48V60H0Z", rock, rockShade, dx: 5, dy: 3); c.box(2, 74, 92, 14, 2, water)
            solid("M2 44H94V76H2Z", 0xdfe3e2, 0xaab2b3, dx: 3, dy: 0); c.box(0, 41, 96, 5, 1, 0xb9c1c3); for x in stride(from: 4, to: 92, by: 11) as StrideTo<CGFloat> { c.box(x, 35, 5, 7, 0.6, 0xc9ced1) }
            for x in [26, 36, 46, 56, 66] as [CGFloat] { solid("M\(x) 54H\(x + 6)L\(x + 8) 82H\(x - 2)Z", white, foam, dx: 2, dy: 0); c.box(x - 0.5, 50, 7, 4, 0.5, 0x5b6c78) }
            c.line("M8 50V75M14 50V75M80 50V75M87 50V75", 0xaab2b3, 1.8); for (x, r) in [(24, 5), (34, 6), (45, 6), (56, 6), (67, 6), (76, 5)] as [(CGFloat, CGFloat)] { c.oval(x, 82, r, 3.4, 0xeaf7fc) }

        case .skyRail:
            solid("M0 64L22 22L36 42L56 12L78 46L88 34L96 50V70H0Z", 0x8fa9b8, 0x67818f, dx: 6, dy: 0); c.shape("M22 22L31 35L26 33L22 39L17 33L14.500 37ZM56 12L69 32L62 29L56 37L49 28L44 30.500ZM88 34L94 45L88 42L83 41Z", white)
            solid("M0 66Q30 58 60 64Q80 60 96 66V88H0Z", 0xc9b86a, 0x9c8c45, dx: 0, dy: 3); for x in [8, 34, 60, 84] as [CGFloat] { c.box(x, 68, 5, 20, 0.6, 0xb3bcc2) }; c.box(0, 64, 96, 5, 0.6, 0xb3bcc2); c.box(0, 64, 96, 2.2, 0.6, 0xe0e5e7)
            for x in [0, 27, 54] as [CGFloat] { solid("M\(x) 47H\(x + 25)V63H\(x)Z", 0x3f8f5a, 0x2b6b40, dx: 2); c.box(x, 58, 25, 2, 0, 0xf0c04e); for d in [3, 10, 17] as [CGFloat] { c.box(x + d, 50.500, 5, 5, 0.8, 0xd2ecf7) } }
            solid("M81 46H88Q95 48 96 63H81Z", 0x3f8f5a, 0x2b6b40, dx: 2); c.shape("M87 50H90Q92.500 51 93 55H87Z", 0xd2ecf7); c.oval(24, 80, 5, 3, 0x4b3a2c); c.line("M21 82V86M27 82V86", 0x4b3a2c, 1.6); c.dot(29, 78, 2.2, 0x4b3a2c)

        case .sunMoon:
            c.box(2, 74, 92, 14, 3, water); for (x, w) in [(28, 24), (70, 20)] as [(CGFloat, CGFloat)] { c.oval(x, 76, w, 4.5, Self.leafShade) }
            func pagoda(_ x: CGFloat, _ n: Int, _ w: CGFloat, _ step: CGFloat, _ wall: UInt32, _ wallShade: UInt32, _ lit: UInt32, _ shade: UInt32) {
                for i in 0..<n { let y = 74 - CGFloat(i) * step, k = w * (1 - CGFloat(i) * 0.06); c.box(x - k * 0.6, y - step, k * 1.2, step, 0.4, wall); c.box(x + k * 0.2, y - step, k * 0.4, step, 0.4, wallShade); c.box(x - 1.6, y - step + 3, 3.2, step - 3, 1.4, 0x5a3d1e); eaves(x, y - step + 2.5, k, 3.6, lit, shade) }
                let top = 74 - CGFloat(n) * step; c.line("M\(x) \(top + 2)V\(top - 7)", Self.goldShade, 2.4); c.dot(x, top - 6, 2, Self.gold)
            }
            pagoda(30, 9, 16, 7, 0xf0c25a, 0xc08a2c, 0xd9952f, 0xa3681a); pagoda(70, 7, 13, 6.2, 0xe9eef1, 0xb9c4cb, 0x8fa0ac, 0x667985)
            c.line("M26 79V86M30 79V87M34 79V86", 0xf3d58c, 2); c.line("M67 79V84M70 79V85M73 79V84", white, 2)

        case .bigBuddha:
            solid("M6 88Q20 68 48 70Q76 68 90 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 3); solid("M41 88L43 70H53L55 88Z", 0xe9e4d8, 0xbdb5a2, dx: 3, dy: 0); c.line("M42 75H54M41.500 80H54.500M41 85H55", 0xa89f8b, 1.2)
            c.box(20, 65, 56, 7, 1, 0xe9e4d8); c.box(20, 69, 56, 3, 1, 0xbdb5a2); for x in [25, 33, 41, 49, 57, 65, 71] as [CGFloat] { c.shape("M\(x - 5) 60Q\(x) 54 \(x + 5) 60Q\(x + 3) 67 \(x) 67Q\(x - 3) 67 \(x - 5) 60Z", 0xc79a55) }
            solid("M20 60Q18 50 32 49Q28 30 42 26H54Q68 30 64 49Q78 50 76 60Q48 65 20 60Z", bronze, bronzeShade, dx: 5, dy: 3); c.shape("M42 27Q48 44 54 27Z", 0xc9a46a); c.line("M36 34Q44 48 62 52M60 33Q56 44 46 49", bronzeShade, 1.8)
            // One hand is raised, one rests.
            c.line("M33 38V47", bronzeShade, 6); solid("M29 40V30Q32 27 35 30V40Z", 0xc9a46a, bronzeShade, dx: 1.5); c.oval(58, 54, 6, 2.8, 0xc9a46a); ball(48, 16, 9.5, bronze, bronzeShade); ball(48, 6.500, 4.6, 0x7f6237, 0x5f4722); c.shape("M38.500 15Q38 6 48 6Q58 6 57.500 15Q53 10 48 11Q43 10 38.500 15Z", 0x7f6237); c.line("M42.500 17Q44.500 18.500 46.500 17M49.500 17Q51.500 18.500 53.500 17M46 21.500Q48 22.800 50 21.500", 0x5f4722, 1.3)

        case .lingshan:
            solid("M2 88Q22 64 48 70Q74 64 94 88Z", Self.pine, Self.pineShade, dx: 3, dy: 3); c.oval(48, 82, 22, 5, 0xbdb5a2); for x in [32, 40, 48, 56, 64] as [CGFloat] { c.shape("M\(x - 6) 78Q\(x) 70 \(x + 6) 78Q\(x) 86 \(x - 6) 78Z", 0xd8b46c) }
            solid("M36 79L34 40Q34 26 44 24H52Q62 26 62 40L60 79Q48 83 36 79Z", bronze, bronzeShade, dx: 5, dy: 0); c.shape("M42 25Q48 40 54 25Z", 0xc9a46a); c.line("M39 36Q48 54 58 36M38 48Q48 64 59 48M38 60Q48 74 59 60M42 74V79M54 74V79", bronzeShade, 1.8)
            c.line("M35 38L31 50", bronze, 6.500); c.line("M61 38L67 52", bronzeShade, 6.500); solid("M27 50V40Q30 37 33 40V51Z", 0xc9a46a, bronzeShade, dx: 1.5); c.oval(68, 56, 2.8, 4.2, 0xc9a46a)
            ball(48, 15, 8.5, bronze, bronzeShade); ball(48, 6, 4, 0x7f6237, 0x5f4722); c.shape("M39.500 14Q39 6 48 6Q57 6 56.500 14Q52 9.500 48 10Q44 9.500 39.500 14Z", 0x7f6237); c.line("M43 16Q44.800 17.300 46.600 16M49.400 16Q51.200 17.300 53 16M46.300 20Q48 21.200 49.700 20", 0x5f4722, 1.2)

        case .tengwang:
            solid("M6 74H90V88H6Z", 0xc9ced1, 0x979fa6, dx: 5); c.line("M7 81H89", 0xaab2b8, 1.4); c.shape("M41 74H55L58 88H38Z", Self.marbleShade); c.line("M41 78H55M40 82H56", Self.marble, 1.6)
            storey(48, 60, 32, 14, 9); eaves(48, 61, 43, 8, 0x4a9c86, 0x2f7463); storey(48, 46, 25, 10, 7); eaves(48, 47, 35, 7, 0x4a9c86, 0x2f7463); storey(48, 33, 19, 9, 6); eaves(48, 35, 29, 8, 0x4a9c86, 0x2f7463)
            solid("M34 14H62Q65 22 78 24Q48 31 18 24Q31 22 34 14Z", 0x4a9c86, 0x2f7463); c.box(33, 12, 30, 3.4, 1.4, 0x2f7463); c.shape("M33 13V6L38 12ZM63 13V6L58 12Z", Self.gold); c.box(40, 39, 16, 5, 1, 0x2a4a7c); c.line("M43 41.500H53", Self.gold, 1.6)

        case .yueyang:
            sea(80); solid("M10 68H86V82H10Z", 0xa8a59b, 0x7f7c74); c.line("M11 75H85", 0x8f8c84, 1.4)
            storey(48, 54, 27, 14, 8); eaves(48, 55, 37, 8, 0xe5a93a, 0xb87d1f); storey(48, 39, 21, 10, 6); eaves(48, 41, 31, 8, 0xe5a93a, 0xb87d1f)
            // The top roof swells like a general's helmet.
            storey(48, 28, 15, 7, 5); solid("M48 4Q50 10 58 12Q66 16 64 21Q70 25 78 26Q48 34 18 26Q26 25 32 21Q30 16 38 12Q46 10 48 4Z", 0xe5a93a, 0xb87d1f, dx: 6); c.line("M20 26.500Q48 34 76 26.500", 0xf6d58c, 1.8); ball(48, 5, 3, 0xd9483b, 0xa53f26); c.line("M40 14Q35 19 35 24M56 14Q61 19 61 24", 0xb87d1f, 1.4)

        case .penglai:
            sea(76); solid("M6 84L12 56Q24 46 36 50Q56 44 74 52Q86 56 92 84Q48 90 6 84Z", 0xc98f5c, 0x99643a, dx: 6, dy: 3); c.line("M18 66L26 76M50 62L46 78M72 64L80 76", 0x99643a, 2); c.shape("M10 60Q24 46 40 52Q58 44 88 60Q60 56 44 60Q26 54 10 60Z", Self.leaf)
            c.box(22, 44, 56, 9, 0.6, 0xa8a59b); for x in stride(from: 22, to: 76, by: 7) as StrideTo<CGFloat> { c.box(x, 41, 4, 4, 0.4, 0xa8a59b) }; storey(52, 31, 18, 11, 6); eaves(52, 32, 26, 7, roof, roofShade); storey(52, 19, 13, 7, 5); eaves(52, 21, 21, 9, roof, roofShade); c.box(42, 10, 20, 2.8, 1.2, roofShade)
            for (x, y, r) in [(14, 52, 7), (84, 54, 7), (26, 46, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }; c.oval(12, 30, 11, 3, 0xeef5f7); c.oval(20, 27, 8, 3, 0xeef5f7); c.oval(86, 22, 9, 3, 0xeef5f7)

        case .leifeng:
            solid("M2 88Q24 68 48 74Q72 68 94 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 3); c.box(24, 74, 48, 7, 1, Self.marble); c.box(24, 78, 48, 3, 1, Self.marbleShade)
            for (i, w) in ([20, 18.5, 17, 15.5, 14] as [CGFloat]).enumerated() { let y = 74 - CGFloat(i) * 11.5; storey(48, y - 10, w, 10, 6); eaves(48, y - 9, w * 1.45, 5.5, 0x7d6a5a, 0x57483c); c.line("M\(48 - w * 1.4) \(y - 11.6)Q48 \(y - 5.200) \(48 + w * 1.4) \(y - 11.6)", Self.gold, 1.3) }
            solid("M48 7Q50 13 64 17H32Q46 13 48 7Z", 0x7d6a5a, 0x57483c); c.line("M48 9V-2", Self.gold, 2.6); c.line("M45 5H51M45.500 2H50.500", Self.gold, 1.6); for (x, y) in [(12, 80), (84, 80)] as [(CGFloat, CGFloat)] { ball(x, y, 7, 0xe88a3c, 0xbd6323) }
        default: break
        }
    }
}
