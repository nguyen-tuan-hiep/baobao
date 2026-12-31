import SwiftUI

/// Explore's mountains, lakes and shores, and the tombs and peaks among them: the seventh set.
extension ExploreArt {
    func drawScenes(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let rock: UInt32 = 0x7f93a3, rockShade: UInt32 = 0x5b6d7d, snow: UInt32 = 0xf9fbfc, snowShade: UInt32 = 0xccdbe6, water: UInt32 = 0x4fb4dc, foam: UInt32 = 0xd2f1fb
        let jade: UInt32 = 0x3fc1bd, jadeShade: UInt32 = 0x27938f, red: UInt32 = 0xd4704a, redShade: UInt32 = 0xa34d30, sand: UInt32 = 0xf0cf8a, sandShade: UInt32 = 0xd0a55a, dark: UInt32 = 0x4a3428, roof: UInt32 = 0x5b6872, roofShade: UInt32 = 0x3f4a54
        let grass: UInt32 = 0x9ccb5d, grassShade: UInt32 = 0x78a843, white: UInt32 = 0xffffff
        /// A mountain with snow on its upper part.
        func peak(_ x: CGFloat, _ top: CGFloat, _ half: CGFloat, _ base: CGFloat, snowy: CGFloat = 0.42) {
            let h = base - top, s = half * snowy, y = top + h * snowy
            solid("M\(x - half) \(base)L\(x - 2) \(top + 2)Q\(x) \(top - 1) \(x + 2) \(top + 2)L\(x + half) \(base)Z", rock, rockShade, dx: half * 0.42, dy: 0)
            if snowy > 0 { solid("M\(x - s) \(y)L\(x - 2) \(top + 2)Q\(x) \(top - 1) \(x + 2) \(top + 2)L\(x + s) \(y)L\(x + s * 0.5) \(y - h * 0.07)L\(x + s * 0.15) \(y + h * 0.08)L\(x - s * 0.3) \(y - h * 0.06)Z", snow, snowShade, dx: s * 0.5, dy: 0) }
        }
        func lake(_ y: CGFloat, _ lit: UInt32 = 0x4fb4dc, _ shade: UInt32 = 0x2f8dba) { solid("M1 \(y + 3)Q48 \(y - 5) 95 \(y + 3)V82Q48 92 1 82Z", lit, shade, dx: 0, dy: 3); c.line("M10 \(y + 7)H24M42 \(y + 6)H58M72 \(y + 8)H86", foam, 1.5) }
        func fir(_ x: CGFloat, _ y: CGFloat, _ h: CGFloat, snowy: Bool = false) {
            c.line("M\(x) \(y)V\(y - h * 0.3)", Self.bark, h * 0.1)
            for (a, w) in [(0.15, 0.32), (0.4, 0.25), (0.62, 0.18)] as [(CGFloat, CGFloat)] { solid("M\(x) \(y - h * (a + 0.42))L\(x + h * w) \(y - h * a)H\(x - h * w)Z", snowy ? 0xe9f2f4 : Self.pine, snowy ? 0x8fb8b4 : Self.pineShade, dx: h * 0.09, dy: 0) }
        }
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade)
        }
        func cloud(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) { c.oval(x, y, r * 2.2, r * 0.8, 0xeef5f8); c.dot(x - r * 0.6, y - r * 0.4, r * 0.8, 0xeef5f8); c.dot(x + r * 0.5, y - r * 0.6, r, 0xeef5f8) }
        func temple(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ wall: UInt32, _ tile: UInt32, _ tileShade: UInt32) { c.box(x - w * 0.7, y - w * 0.7, w * 1.4, w * 0.7, 0, wall); c.box(x - w * 0.18, y - w * 0.5, w * 0.36, w * 0.5, 1, dark); eaves(x, y - w * 0.6, w, w * 0.6, tile, tileShade) }

        switch self {
        case .qinTomb:
            // The mound over the first emperor, a pyramid cut short, and the stone that names it.
            solid("M0 82L22 34Q24 30 30 30H66Q72 30 74 34L96 82Q48 92 0 82Z", grass, grassShade, dx: 14, dy: 2); solid("M22 34Q24 30 30 30H66Q72 30 74 34L78 42H18Z", 0xb4dc78, grass, dx: 6, dy: 0)
            c.shape("M43 82L46 32H50L53 82Z", 0xe8dcbc); c.line("M44 76H52.5M44.4 69H52M44.8 62H51.6M45.2 55H51.2M45.5 48H50.8M45.8 41H50.4", 0xbba878, 1.4)
            for (x, y, h) in [(12, 80, 20), (24, 84, 24), (74, 84, 24), (86, 80, 20), (30, 54, 13), (67, 54, 13)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, h) }
            c.box(36, 82, 24, 6, 1, 0x8e959b); solid("M40 62Q40 56 48 56Q56 56 56 62V83H40Z", 0xc9ced1, 0x979fa6, dx: 3); c.box(44, 62, 8, 17, 1, 0x6e767d); c.line("M46 66H50M46 70H50M46 74H50", 0xe8dcbc, 1.4)

        case .jadeDragon:
            peak(20, 34, 26, 74, snowy: 0.6); peak(76, 30, 26, 74, snowy: 0.6); peak(48, 8, 34, 76, snowy: 0.62); c.line("M44 26L40 36M54 24L58 36M66 46L70 54M24 46L20 54", rockShade, 1.8)
            lake(74, jade, jadeShade); for (x, h) in [(8, 22), (18, 17), (80, 18), (90, 23)] as [(CGFloat, CGFloat)] { fir(x, 78, h) }

        case .tigerGorge:
            solid("M0 88V18L16 12L30 30L34 54L44 78V88Z", rock, rockShade, dx: 7, dy: 0); solid("M96 88V8L80 16L66 34L62 56L52 78V88Z", rock, rockShade, dx: 7, dy: 0); c.line("M8 30L20 46M6 50L24 66M88 28L76 44M90 52L74 66", rockShade, 2)
            solid("M22 88Q34 76 34 64Q40 58 48 60Q58 58 62 64Q62 76 76 88Z", 0x5cc4c0, 0x369a97, dx: 3); c.line("M36 70Q42 66 48 70Q54 74 60 70M32 78Q40 74 48 79Q56 84 66 78", white, 2.4); solid("M42 78L46 68L55 69L58 79Z", 0x6b5a4c, 0x4d3f34)
            // Mid-leap.
            let k = c.about(48, 34, turn: -10); k.solid("M26 34Q28 26 42 27H58Q64 20 72 22Q80 24 79 32Q76 38 68 37Q64 42 56 41L66 50L62 52L48 42H40L24 50L22 46L31 39Q26 40 26 34Z", 0xf5a03c, 0xcf7420, dx: 3); k.line("M36 28L38 38M43 27.5L45 38M50 27.5L52 37", dark, 2.2); k.line("M27 33Q16 32 14 22", 0xf5a03c, 3.4); k.dot(72, 28.5, 1.5, dark); k.dot(68, 21.5, 2.4, 0xcf7420); k.oval(76, 33, 3, 2.2, 0xfff1dc)
            fir(10, 20, 14); fir(88, 16, 14)

        case .luguLake:
            solid("M0 58Q18 28 38 46Q58 18 96 56V66H0Z", 0x7fb08a, 0x5b8c6c, dx: 0, dy: 3); lake(58, 0x3d95d0, 0x2670a6); solid("M54 62Q66 46 82 62Q68 66 54 62Z", Self.leaf, Self.leafShade, dx: 3); fir(62, 60, 14); fir(74, 60, 16); c.box(64.5, 54, 7, 6, 0.5, 0xf6f3ec); c.shape("M62.5 55L68 50L73.5 55Z", Self.red)
            // The dugout they call a pig-trough boat.
            solid("M10 72Q34 80 62 71Q58 84 48 84H24Q14 84 10 72Z", 0x9a6238, 0x714425); c.line("M22 79Q36 82 52 78", 0x714425, 1.6)
            c.line("M50 56L58 84", Self.bark, 2); solid("M34 76V64Q34 58 40 58Q46 58 46 64V76Z", 0xe2574c, 0xb23a33, dx: 3); c.box(33, 71, 14, 6, 1, white); c.dot(40, 53, 4.6, 0xf6d2ab); c.shape("M34.5 52Q35 45 41 45Q47 46 46 53Q42 48 34.5 52Z", dark); c.dot(44, 47, 1.8, 0xef7ba5); c.line("M45 63L51 62", 0xe2574c, 3)

        case .erhai:
            solid("M0 50Q16 24 36 40Q56 16 74 36Q86 28 96 46V60H0Z", 0x6f9fbd, 0x4f7f9f, dx: 0, dy: 3); solid("M48 26Q56 16 66 27L60 30L56 27L52 31Z", snow, snowShade, dx: 3); lake(56, 0x57b7e6, 0x3590c2)
            // The lone tree standing in the lake, and gulls from Siberia.
            c.line("M30 80Q34 62 32 44M33 58Q42 50 46 40M32 52Q22 46 20 38", Self.bark, 3.4); for (x, y, r) in [(32, 34, 12), (18, 38, 8), (46, 38, 9), (34, 24, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }; c.oval(31, 81, 12, 2, foam)
            for (x, y, s) in [(70, 50, 1.2), (84, 62, 0.9), (62, 70, 1)] as [(CGFloat, CGFloat, CGFloat)] { let k = c.about(x, y, sx: s, sy: s); k.shape("M\(x - 11) \(y - 6)Q\(x - 5) \(y - 7) \(x) \(y)Q\(x + 5) \(y - 7) \(x + 11) \(y - 6)Q\(x + 5) \(y - 2) \(x + 2) \(y + 4)Q\(x - 1) \(y + 5) \(x - 3) \(y + 2)Q\(x - 5) \(y - 3) \(x - 11) \(y - 6)Z", white); k.dot(x + 4, y + 3, 2.4, white); k.line("M\(x + 6) \(y + 3.4)H\(x + 8.6)", Self.red, 1.4) }

        case .qinghaiLake:
            solid("M0 38Q22 22 46 32Q72 18 96 34V46H0Z", 0x93b7a5, 0x6d9583, dx: 0, dy: 3); c.box(0, 40, 96, 24, 2, 0x2f8fd0); c.box(0, 40, 96, 7, 2, 0x5bb2e6); c.line("M10 52H26M40 50H58M68 55H86M26 58H44", foam, 1.5)
            solid("M0 62Q30 54 60 61Q80 65 96 59V84Q48 92 0 84Z", 0xffd93b, 0xd9a91a, dx: 0, dy: 3); for i in 0..<16 { let x = CGFloat(i * 37 % 92) + 2, y = 66 + CGFloat(i * 23 % 18); c.dot(x, y, 1.6, 0xfff0a0); c.dot(x + 3, y + 2, 1.2, Self.leaf) }
            // Prayer flags on a pole.
            c.line("M48 80V10", Self.bark, 3); for (s, x) in [(1, 0), (-1, 0)] as [(CGFloat, CGFloat)] { let k = c.about(48 + x, 0, sx: s); k.line("M48 12Q66 34 90 60", 0x8a7a5a, 1.2); for (i, col) in ([0x3d7fd0, 0xffffff, 0xe2574c, 0x4fae5a, 0xffc83d, 0x3d7fd0] as [UInt32]).enumerated() { let t = CGFloat(i) * 6.4; k.shape("M\(52 + t) \(17.5 + t * 1.12)L\(57 + t) \(23 + t * 1.12)L\(55.5 + t) \(32 + t * 1.1)L\(50.5 + t) \(27 + t * 1.1)Z", col) } }

        case .sayram:
            for (x, y, h) in [(16, 26, 24), (42, 18, 28), (72, 22, 30)] as [(CGFloat, CGFloat, CGFloat)] { peak(x, y, h, 50, snowy: 0.7) }
            c.box(0, 46, 96, 22, 2, 0x1f7fd0); c.box(0, 46, 96, 7, 2, 0x4aa8ee); c.line("M8 58H24M36 56H52M66 60H84", foam, 1.5); solid("M0 68Q30 60 58 67Q80 71 96 65V84Q48 92 0 84Z", grass, grassShade, dx: 0, dy: 3)
            for i in 0..<14 { let x = CGFloat(i * 41 % 90) + 3, y = 71 + CGFloat(i * 17 % 13); c.dot(x, y, 1.8, i % 2 == 0 ? 0xa678d8 : 0xffd93b) }
            // A pair of swans.
            for (x, y, s) in [(34, 62, 1), (58, 64, -1)] as [(CGFloat, CGFloat, CGFloat)] { let k = c.about(x, y, sx: s); k.solid("M\(x - 12) \(y - 6)Q\(x - 8) \(y - 10) \(x) \(y - 7)Q\(x + 5) \(y - 6) \(x + 5) \(y - 12)Q\(x + 2) \(y - 22) \(x + 9) \(y - 22)Q\(x + 14) \(y - 21) \(x + 12) \(y - 17)L\(x + 9) \(y - 18)Q\(x + 8) \(y - 14) \(x + 10) \(y - 8)Q\(x + 10) \(y + 2) \(x - 2) \(y + 2)Q\(x - 10) \(y + 2) \(x - 12) \(y - 6)Z", white, 0xcfdde6, dx: 2); k.line("M\(x + 12) \(y - 18)L\(x + 15) \(y - 16)", 0xf2a03a, 2) }

        case .yading:
            peak(20, 38, 25, 72, snowy: 0.7); peak(80, 40, 24, 72, snowy: 0.7); peak(48, 6, 32, 74, snowy: 0.75); c.line("M42 22L36 40M54 20L62 42", 0xb4c8d6, 1.8)
            solid("M0 74Q48 58 96 74V84Q48 92 0 84Z", 0xc9b04e, 0x9f8a35, dx: 0, dy: 3); solid("M22 78Q26 68 48 68Q72 68 76 78Q70 85 48 85Q26 85 22 78Z", jade, jadeShade, dx: 0, dy: 3); c.line("M34 75H46M52 79H64", 0xd2f4f4, 1.5)
            for (x, y, k) in [(8, 74, 0), (17, 80, 1), (82, 80, 1), (90, 74, 0)] as [(CGFloat, CGFloat, Int)] { ball(x, y, 6, k == 0 ? 0xf0a035 : Self.pine, k == 0 ? 0xc87a1e : Self.pineShade) }

        case .siguniang:
            // Four sisters in a row, the youngest the tallest.
            peak(14, 46, 18, 76, snowy: 0.6); peak(33, 38, 19, 76, snowy: 0.6); peak(52, 30, 20, 76, snowy: 0.6); peak(74, 8, 24, 77, snowy: 0.66)
            solid("M0 76Q30 66 60 74Q80 78 96 72V84Q48 92 0 84Z", grass, grassShade, dx: 0, dy: 3); for (x, h) in [(8, 20), (20, 24), (32, 18), (66, 18), (86, 22)] as [(CGFloat, CGFloat)] { fir(x, 84, h) }; c.line("M40 86Q50 80 46 76Q44 73 52 72", water, 3.4)

        case .wutai:
            solid("M0 62Q8 34 20 34H34Q44 20 56 20H68Q82 24 96 60V80H0Z", 0x7fb08a, 0x5b8c6c, dx: 4, dy: 3); solid("M0 82Q48 70 96 82V84Q48 92 0 84Z", grass, grassShade, dx: 0, dy: 2)
            temple(18, 82, 15, Self.red, 0xf2b53a, 0xc98a1e); temple(78, 82, 15, Self.red, 0xf2b53a, 0xc98a1e)
            // The great white stupa.
            c.box(32, 74, 32, 10, 1, 0xd2ccbd); c.box(32, 74, 28, 8, 1, 0xf6f3ec); solid("M37 74Q28 44 48 44Q68 44 59 74Z", white, 0xcfd6da); c.line("M35 60Q48 65 61 60", Self.goldShade, 1.8); solid("M42 45L46 18H50L54 45Z", white, 0xcfd6da, dx: 4, dy: 0); c.line("M43.5 38H52.5M44.5 31H51.5M45.3 25H50.7", 0xb9c3c9, 1.4); solid("M37 18Q48 11 59 18L57 21H39Z", Self.gold, Self.goldShade); c.dot(48, 10, 3.2, Self.gold)

        case .putuoshan:
            lake(70); solid("M14 80Q20 62 48 62Q76 62 82 80Q48 88 14 80Z", 0x9aa39c, 0x737c76, dx: 3, dy: 3); for (x, r) in [(20, 6), (76, 6), (30, 5), (68, 5)] as [(CGFloat, CGFloat)] { ball(x, 71, r, Self.leaf, Self.leafShade) }
            let g = Self.gold, s = Self.goldShade
            for t in stride(from: -48.0, through: 48, by: 16) { let k = c.about(48, 66, turn: t); k.oval(48, 59, 4.4, 7.5, s); k.oval(47.4, 59, 3.4, 6.6, 0xffdc7a) }
            solid("M36 62Q32 40 40 28Q48 22 56 28Q64 40 60 62Z", g, s); c.line("M42 34Q48 50 44 61M54 34Q50 48 54 61", s, 1.8); c.dot(48, 16, 14, 0xffe9a8); c.dot(48, 16, 12, 0xfff6d8); solid("M41 17Q41 8 48 8Q55 8 55 17Q55 25 48 25Q41 25 41 17Z", 0xffdc7a, g); c.shape("M41 13Q42 3 48 2Q54 3 55 13Q48 8 41 13Z", s); c.line("M44.5 16.5H46.5M49.5 16.5H51.5M46.5 21Q48 22 49.5 21", 0x9c6a10, 1.3)
            c.line("M59 34Q68 32 68 24", g, 5); c.dot(68, 20, 5.6, s); c.dot(68, 20, 4, 0xffdc7a); c.dot(68, 20, 1.6, s)

        case .jiuhua:
            for (x, y, h) in [(16, 30, 16), (80, 28, 16), (34, 14, 17), (62, 16, 17)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x - h) 84L\(x - 6) \(y + 6)Q\(x) \(y - 6) \(x + 6) \(y + 6)L\(x + h) 84Z", 0x8fa98f, 0x688468, dx: 6, dy: 0); ball(x - 2, y + 4, 5, Self.pine, Self.pineShade); ball(x + 4, y + 8, 4, Self.pine, Self.pineShade) }
            cloud(18, 52, 6); cloud(80, 54, 6); solid("M0 84Q48 62 96 84Q48 92 0 84Z", Self.leaf, Self.leafShade, dx: 0, dy: 3)
            c.box(30, 56, 36, 24, 0, 0xc4923a); c.box(30, 56, 32, 24, 0, 0xeabf5c); for x in [34, 54] as [CGFloat] { c.box(x, 62, 6, 7, 1, dark) }; c.box(43, 64, 9, 16, 4, Self.red); eaves(48, 58, 27, 10, roof, roofShade); c.box(38, 40, 20, 9, 0, 0xeabf5c); c.box(45, 42, 6, 6, 1, dark); eaves(48, 42, 18, 10, roof, roofShade); c.line("M48 32V26", Self.goldShade, 2.4); ball(14, 80, 6, Self.pine, Self.pineShade); ball(83, 80, 6, Self.pine, Self.pineShade)

        case .qiandao:
            solid("M1 40Q48 26 95 40V80Q48 92 1 80Z", 0x3fa9d4, 0x2683ac, dx: 0, dy: 3); c.line("M8 48H20M34 44H46M72 47H86M24 60H34M58 62H68M8 72H20M40 78H56M76 74H88", foam, 1.5)
            for (x, y, w) in [(26, 42, 10), (60, 40, 12), (84, 56, 9), (14, 60, 10), (46, 56, 14), (74, 70, 14), (30, 76, 13), (58, 82, 8)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y, w, w * 0.32, 0xe8c98a); solid("M\(x - w * 0.86) \(y)Q\(x - w * 0.7) \(y - w * 0.85) \(x - w * 0.1) \(y - w * 0.85)Q\(x + w * 0.7) \(y - w * 0.8) \(x + w * 0.86) \(y)Q\(x) \(y + w * 0.24) \(x - w * 0.86) \(y)Z", Self.leaf, Self.leafShade, dx: 3); ball(x - w * 0.2, y - w * 0.8, w * 0.3, Self.pine, Self.pineShade) }
            solid("M86 82L92 83L90 86H80L78 82Z", white, 0xcfd6da, dx: 1); c.box(81, 78, 7, 4, 1, 0x3d7fd0)

        case .qingcheng:
            solid("M0 70Q10 30 28 34Q38 8 54 18Q72 14 80 38Q92 42 96 70V84H0Z", 0x4fa06a, 0x347a4e, dx: 4, dy: 3); cloud(16, 44, 6); cloud(80, 34, 5)
            for (x, y, r) in [(10, 66, 9), (24, 58, 9), (74, 56, 9), (88, 66, 9), (36, 34, 7), (62, 32, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            c.shape("M38 88L44 66H52L58 88Z", 0xd6d2c2); c.line("M41 83H55M42.5 78H53.5M43.5 73H52.5", 0xaaa591, 1.6)
            c.line("M26 86V54M70 86V54", 0x8f2f27, 5); c.box(24, 82, 8, 6, 1, 0x979fa6); c.box(66, 82, 8, 6, 1, 0x979fa6); c.box(24, 52, 48, 8, 1, 0x2b7a6a); eaves(48, 54, 32, 12, roof, roofShade)
            // The sign of yin and yang.
            c.dot(48, 36, 8.6, Self.goldShade); c.dot(48, 36, 7.4, white); c.shape("M48 28.6C57.87 28.6 57.87 43.4 48 43.4C43.07 43.4 43.07 36 48 36C52.93 36 52.93 28.6 48 28.6Z", 0x33302f); c.dot(48, 32.3, 1.3, 0x33302f); c.dot(48, 39.7, 1.3, white)

        case .wulong:
            solid("M0 84V20Q18 4 40 10Q72 0 96 22V84H76Q78 44 54 38Q26 38 24 84Z", 0xa9a18c, 0x7d7663, dx: 5, dy: 3); c.line("M8 30L12 52M84 30L86 56M34 20L52 24M66 18L74 30", 0x7d7663, 2.2)
            for (x, y, r) in [(8, 18, 8), (26, 9, 8), (46, 9, 7), (66, 9, 8), (88, 20, 8), (18, 60, 5), (82, 62, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            c.shape("M24 84Q26 38 54 38Q78 44 76 84Z", 0xdff0e2); solid("M10 84Q48 72 88 84Q48 92 10 84Z", grass, grassShade, dx: 0, dy: 2)
            // The old post house at the bottom.
            c.box(34, 68, 32, 13, 0, 0x9a6238); c.box(40, 71, 6, 10, 0.5, dark); c.box(54, 71, 6, 6, 0.5, 0xffdf8c); eaves(50, 70, 23, 9, roof, roofShade); c.line("M66 42Q64 54 67 66", 0xbfe6f2, 2.6)

        case .tianya:
            lake(60, 0x3fc0dc, 0x2597b4); solid("M0 78Q40 66 96 76V84Q48 92 0 84Z", 0xfbe7b8, 0xdcbd7c, dx: 0, dy: 3)
            solid("M8 80Q4 48 20 38Q34 30 42 44Q50 60 46 80Z", 0xb4aa9c, 0x857b6e); solid("M44 82Q42 62 54 58Q68 54 72 68Q76 78 72 83Z", 0xc4baab, 0x93897b); solid("M72 84Q72 74 80 73Q90 73 90 84Z", 0xb4aa9c, 0x857b6e, dx: 3)
            c.line("M21 48H31M19 54.5H33M26 48Q26 59 19 65M26 55Q28 62 33 65", 0xd0382c, 2.2)
            c.line("M76 74Q82 48 74 20", Self.bark, 4); for t in [-80, -45, -10, 30, 70, 110] as [Double] { let k = c.about(74, 20, turn: t); k.shape("M74 20Q84 8 96 16Q86 14 74 20Z", Self.leaf); k.line("M75 19Q85 11 94 15.5", Self.leafShade, 1.2) }; c.dot(72, 24, 2.6, 0x7c5636); c.dot(77, 24.5, 2.6, 0x7c5636)

        case .tianmen:
            // A gate of sky right through the mountain, and the stairs up to it.
            solid("M2 86L10 44L20 22L36 8L58 6L74 18L86 42L94 86Z", 0x93a08f, 0x6b7868, dx: 8, dy: 0); c.line("M14 50L22 62M22 30L26 46M78 34L72 46M84 58L76 70M44 12L52 14", 0x6b7868, 2.2)
            c.shape("M36 58V38Q36 22 47 22Q59 22 59 38V58Z", 0x566252); c.shape("M38 58V38Q38 24 48 24Q59 24 59 38V58Z", 0xd8eefa); cloud(46, 50, 4)
            c.shape("M30 88L40 57H56L66 88Z", 0xe4ddc8); c.line("M38 62.5H58M37 68H59.5M35 73.5H61.5M33 79H63M32 84H65", 0xb5ab90, 1.6); for (x, y, r) in [(12, 80, 8), (24, 84, 7), (74, 84, 7), (86, 80, 8), (30, 14, 6), (66, 14, 6), (17, 34, 5), (80, 40, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .baotu:
            c.line("M14 60V38M30 60V38M66 60V38M82 60V38", Self.red, 3.6); c.box(12, 46, 72, 16, 0, 0x7c231d); c.line("M14 62V36M30 62V36M48 62V36M66 62V36M82 62V36", Self.red, 3.6); eaves(48, 38, 44, 13, roof, roofShade); c.box(36, 19, 24, 7, 0, Self.red); eaves(48, 21, 24, 11, roof, roofShade)
            c.box(3, 62, 90, 24, 8, 0xc9ced1); c.box(3, 62, 90, 21, 8, 0xe4e7e8); c.box(8, 66, 80, 15, 6, jade); c.line("M14 77H26M70 78H82", 0xd2f4f4, 1.5)
            for x in [27, 48, 69] as [CGFloat] { c.oval(x, 75, 9, 3, 0xd2f4f4); solid("M\(x - 5) 75Q\(x - 7) 60 \(x) 56Q\(x + 7) 60 \(x + 5) 75Z", white, 0xbfe6f2, dx: 3); c.dot(x - 7, 62, 1.6, white); c.dot(x + 7, 61, 1.6, white) }

        case .yuntai:
            solid("M0 86V14L14 8L30 12L36 40L34 86Z", red, redShade, dx: 5, dy: 0); solid("M96 86V10L82 6L66 12L60 40L62 86Z", red, redShade, dx: 5, dy: 0); c.box(30, 26, 36, 58, 0, 0xb85c3c); c.line("M0 28H30M0 42H33M0 56H33M0 70H33M66 24H96M62 40H96M62 56H96M62 70H96", redShade, 1.8)
            c.shape("M41 26H55L58 78H38Z", 0xdff3fa); c.line("M44 30L43 74M49 28V76M54 32L55 72", 0xa5d8ea, 1.8); solid("M14 84Q18 74 48 74Q78 74 82 84Q48 92 14 84Z", jade, jadeShade, dx: 0, dy: 2); c.oval(48, 78, 14, 3, white)
            for (x, y, r) in [(6, 12, 7), (20, 8, 7), (76, 7, 7), (90, 10, 7), (36, 25, 5), (61, 25, 5), (6, 82, 7), (90, 82, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }

        case .shapotou:
            solid("M0 60Q22 14 46 30Q66 40 96 26V70H0Z", sand, sandShade, dx: 0, dy: 3); c.shape("M22 30Q32 22 46 30Q42 46 54 64H30Q38 44 22 30Z", sandShade); c.line("M60 44Q76 48 92 40M62 54Q78 58 94 52M6 56Q14 50 20 40", sandShade, 1.6)
            solid("M0 62Q48 54 96 64V84Q48 92 0 82Z", 0xd6a557, 0xb07f38, dx: 0, dy: 3); c.line("M6 70H20M74 72H90M10 80H24M72 82H84", 0xf3d9a0, 1.5)
            // A raft of blown-up sheepskins.
            for x in [30, 39, 48, 57, 66] as [CGFloat] { ball(x, 80, 5.4, 0xc98a5c, 0x9a6238) }; c.line("M24 74H72M26 71H70", Self.bark, 2.2); for (x, k) in [(38, 0xe2574c), (56, 0x3d7fd0)] as [(CGFloat, UInt32)] { c.box(x - 4.5, 59, 9, 12, 3, k); c.dot(x, 55, 4.2, 0xf6d2ab); c.shape("M\(x - 6) 54Q\(x) 45 \(x + 6) 54Z", 0xf0cf8a) }; c.line("M62 60L74 80", Self.bark, 2)

        case .yardang:
            c.dot(76, 18, 9, 0xffc83d); solid("M0 74Q48 62 96 74V84Q48 92 0 84Z", sand, sandShade, dx: 0, dy: 3)
            solid("M4 76L10 40L22 34L30 46L34 76Z", 0xe0a45c, 0xb87a38); solid("M60 78L66 50L64 42L78 36L88 44L92 78Z", 0xe0a45c, 0xb87a38); solid("M26 82L34 54L28 44L36 26L46 20L58 30L54 46L62 58L68 82Z", 0xeab46c, 0xc08542, dx: 7)
            c.line("M33 36H54M31 44H53M33 54H58M31 64H62M29 73H65M10 48H28M8 58H30M7 67H32M67 54H88M65 62H89M63 70H90", 0xb87a38, 1.6)

        case .redBeach:
            c.box(0, 34, 96, 16, 2, 0xa8d8ea); c.line("M8 42H22M60 40H80", foam, 1.5); solid("M0 46Q30 38 60 45Q80 49 96 43V84Q48 92 0 84Z", 0xd8373f, 0xa8232f, dx: 0, dy: 3); for i in 0..<18 { let x = CGFloat(i * 37 % 90) + 3, y = 52 + CGFloat(i * 19 % 32); c.line("M\(x) \(y)V\(y - 4)M\(x) \(y)L\(x + 2.4) \(y - 3)", 0xf0646a, 1.4) }
            c.line("M22 88Q26 72 46 66Q64 60 58 47", 0x5fb6d6, 6); c.line("M60 86L78 62L70 46", 0x714425, 5); c.line("M60 84.5L78 60.5L70 45", 0xb9895a, 3)
            // A crane feeding.
            c.line("M33 60V76M38 60V76", dark, 1.6); solid("M20 52Q26 42 40 46Q48 50 44 57Q34 64 20 52Z", white, 0xcfd6da, dx: 3); c.shape("M20 52Q16 56 17 62Q24 60 28 57Z", dark); c.line("M42 49Q50 42 46 32", white, 3.6); c.line("M45 42Q48 38 46 33", dark, 2.4); c.dot(46, 30, 3.2, white); c.dot(46, 27.8, 1.6, Self.red); c.line("M48.6 30.5L54 32", 0x8a7a5a, 1.6)

        case .snowTown:
            solid("M0 50Q24 26 48 38Q74 22 96 46V84H0Z", 0xd6e6ef, 0xb0c9d8, dx: 0, dy: 3); for (x, y, h) in [(10, 66, 34), (86, 64, 34), (24, 54, 24), (72, 52, 24)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, h, snowy: true) }
            c.box(20, 56, 56, 27, 1, 0x714425); for y in [57, 62, 67, 72, 77] as [CGFloat] { c.box(18, y, 57, 4.4, 2.2, 0xa86d40) }; c.box(42, 64, 11, 19, 1, 0x5a3520); for x in [25, 59] as [CGFloat] { c.box(x, 63, 11, 9, 1, 0xffdf8c); c.line("M\(x + 5.5) 63V72M\(x) 67.5H\(x + 11)", 0x714425, 1.4) }
            // Snow lies on the roofs like icing.
            solid("M12 56Q14 36 34 34H62Q82 36 84 56Q80 62 75 57Q70 63 64 57Q57 62 51 57Q44 63 38 57Q32 62 26 57Q18 63 12 56Z", white, 0xc4d8e6, dx: 3, dy: 4); c.box(62, 26, 8, 12, 1, 0x9c5a3c); solid("M59 28Q60 20 66 20Q73 20 73 28Q66 31 59 28Z", white, 0xc4d8e6, dx: 2)
            for x in [38.5, 56.5] as [CGFloat] { c.oval(x, 66, 3, 3.4, Self.red); c.line("M\(x) 61V63M\(x) 69.5V72", Self.goldShade, 1.2) }; solid("M0 82Q20 74 38 82Q58 76 76 82Q88 78 96 82V85Q48 93 0 85Z", white, 0xc4d8e6, dx: 0, dy: 2)

        case .hengshan:
            solid("M0 82L22 44L34 36L48 10L62 34L76 42L96 82Z", 0x5f9f74, 0x3f7a55, dx: 9, dy: 0); cloud(14, 58, 6); cloud(82, 56, 6); cloud(30, 40, 4)
            c.line("M48 86Q60 78 48 72Q38 66 48 60Q56 54 48 48", 0xe4ddc8, 3); c.box(37, 26, 22, 14, 0, 0x979fa6); c.box(37, 26, 18, 14, 0, 0xc9ced1); c.box(44, 31, 8, 9, 4, dark); eaves(48, 28, 18, 11, 0x6b4a3a, 0x4a3226); c.dot(48, 15, 2.6, Self.red); c.shape("M48 4Q53 10 48 15Q43 10 48 4Z", 0xf2a03a)
            temple(22, 84, 15, 0xc8473b, 0xf2b53a, 0xc98a1e); temple(75, 84, 15, 0xc8473b, 0xf2b53a, 0xc98a1e); for (x, y, r) in [(7, 80, 7), (90, 80, 7), (40, 82, 5), (57, 82, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .danxiaMount:
            solid("M2 72V44Q4 30 18 30H28Q38 32 38 46V72Z", red, redShade); solid("M58 72V38Q60 24 74 24H80Q94 26 94 42V72Z", red, redShade); solid("M28 78V30Q30 12 46 12H54Q68 14 68 32V78Z", 0xe07e54, redShade, dx: 7)
            c.line("M30 34H64M30 46H64M30 58H64M6 46H28M6 58H28M70 40H90M70 54H90", redShade, 1.8); solid("M28 28Q30 8 48 9Q66 10 68 28Q58 20 48 22Q38 20 28 28Z", Self.leaf, Self.leafShade, dx: 3); ball(16, 30, 7, Self.leaf, Self.leafShade); ball(78, 25, 8, Self.leaf, Self.leafShade)
            lake(70); solid("M0 72Q14 60 32 72Q16 78 0 74Z", Self.leaf, Self.leafShade, dx: 0, dy: 2); solid("M96 72Q82 62 66 72Q80 78 96 74Z", Self.leaf, Self.leafShade, dx: 0, dy: 2); solid("M38 78H58L55 83H41Z", 0x9a6238, 0x714425, dx: 2); c.dot(48, 73, 2.4, 0xf6d2ab); c.shape("M43.5 72.5L48 68L52.5 72.5Z", 0xf0cf8a); c.line("M48 75V79", 0x3d7fd0, 4)

        case .weizhou:
            lake(60, 0x3fc0dc, 0x2597b4); solid("M2 74L8 46L26 40L44 48L60 44L74 58L92 62L94 76Q48 86 2 74Z", 0x8a6f62, 0x63504a, dx: 3, dy: 4); c.line("M8 56Q26 50 46 57Q64 54 88 68M6 65Q30 59 60 68", 0x63504a, 2); solid("M8 47Q16 34 28 39Q44 38 60 45Q40 52 8 47Z", Self.leaf, Self.leafShade, dx: 2, dy: 3)
            // Its lighthouse.
            solid("M27 44L30 16H42L45 44Z", white, 0xcfd6da, dx: 4, dy: 0); c.shape("M28.9 26H43.1L43.8 33H28.2Z", Self.red); c.box(27, 13, 18, 4, 1, roof); c.box(31, 6, 10, 8, 1, 0xffdf8c); c.shape("M29 7Q36 -2 43 7Z", Self.red); c.box(33.5, 37, 5, 7, 2, dark)
            ball(12, 42, 5, Self.pine, Self.pineShade); ball(54, 43, 5, Self.pine, Self.pineShade); c.line("M4 80Q16 74 28 80Q40 85 52 80Q64 76 78 81", white, 2.6); solid("M70 40H86L83 45H73Z", 0x3d7fd0, 0x2a5a98, dx: 2); c.shape("M78 24V39H69Z", white); c.shape("M79 28V39H85Z", 0xf0cf8a)

        case .qingshanLake:
            solid("M0 46Q22 22 48 34Q74 18 96 44V56H0Z", 0x7fb08a, 0x5b8c6c, dx: 0, dy: 3); lake(54, 0x57b7c6, 0x35909f)
            // Swamp cypresses stand in the water.
            for (x, y, h) in [(14, 72, 46), (30, 78, 58), (48, 72, 50), (66, 79, 60), (84, 73, 46)] as [(CGFloat, CGFloat, CGFloat)] { c.oval(x, y + 1, 8, 2, foam); c.line("M\(x) \(y)V\(y - h * 0.5)", Self.bark, 3.6); c.line("M\(x - 3) \(y)L\(x) \(y - 9)L\(x + 3) \(y)", Self.bark, 2); solid("M\(x) \(y - h)Q\(x + h * 0.2) \(y - h * 0.5) \(x + h * 0.17) \(y - h * 0.3)Q\(x) \(y - h * 0.22) \(x - h * 0.17) \(y - h * 0.3)Q\(x - h * 0.2) \(y - h * 0.5) \(x) \(y - h)Z", Self.leaf, Self.leafShade, dx: 3) }

        case .nalati:
            for (x, y, h) in [(18, 26, 22), (50, 16, 28), (80, 24, 22)] as [(CGFloat, CGFloat, CGFloat)] { peak(x, y, h, 50, snowy: 0.6) }; solid("M0 52Q24 38 50 48Q76 38 96 50V84Q48 92 0 84Z", grass, grassShade, dx: 0, dy: 3); c.line("M58 48Q48 56 62 62Q76 68 56 76Q44 80 46 88", water, 3.6); for (x, h) in [(8, 18), (18, 22), (88, 20)] as [(CGFloat, CGFloat)] { fir(x, 60, h) }
            solid("M66 70V60H88V70Z", white, 0xcfd6da, dx: 4, dy: 0); solid("M63 61Q77 46 91 61Z", white, 0xcfd6da); c.box(74, 62, 6, 8, 1, Self.red); c.line("M66 62H88", Self.red, 1.4)
            // A horse at grass.
            solid("M18 80V68Q18 62 26 62H38L44 54L50 56L49 61L43 65V80H39V71H23V80Z", 0x9a5a34, 0x703c1e, dx: 3); c.line("M18 65Q12 68 14 76", 0x703c1e, 2.6); c.line("M43 55L38 63", dark, 2.4); for i in 0..<10 { let x = CGFloat(i * 37 % 88) + 4, y = 74 + CGFloat(i * 13 % 11); c.dot(x, y, 1.6, i % 2 == 0 ? 0xffd93b : 0xa678d8) }

        case .karakul:
            peak(30, 12, 34, 58, snowy: 0.85); peak(72, 20, 26, 58, snowy: 0.85); c.line("M26 26L20 42M38 28L44 44M70 32L64 46", 0xb4c8d6, 1.8); lake(56, 0x2a6f9e, 0x1c4f75); c.shape("M14 60L30 74L46 60Z", 0x7fa9c4); c.shape("M60 60L72 70L84 60Z", 0x7fa9c4)
            solid("M0 78Q30 72 60 79Q80 82 96 77V84Q48 92 0 84Z", sand, sandShade, dx: 0, dy: 2)
            solid("M62 80L60 64Q60 58 68 58H76L82 50L90 52L88 58L84 60L82 80H78V70H66V80Z", 0x4a3a34, 0x2f2420, dx: 3); c.line("M83 50Q78 46 80 42M88 51Q92 47 90 43", 0xe8dcbc, 2); c.line("M62 68V78M68 70V76M74 70V76", 0x2f2420, 3)

        case .gongga:
            peak(16, 44, 18, 78, snowy: 0.6); peak(82, 40, 20, 78, snowy: 0.6); peak(48, 3, 38, 80, snowy: 0.8); c.line("M42 16L34 38M54 18L64 42M46 30L42 48M66 44L72 56", 0xb4c8d6, 2)
            // A glacier comes down into the forest.
            solid("M42 58Q48 54 54 58L60 82H34Z", 0xd6ecf5, 0xa5cbdc, dx: 3); c.line("M42 66H54M40 73H57", 0x8fbdd2, 1.4); for (x, h) in [(8, 20), (20, 26), (31, 20), (66, 21), (78, 26), (90, 20)] as [(CGFloat, CGFloat)] { fir(x, 86, h) }; cloud(20, 34, 5); cloud(80, 30, 5)

        case .yalong:
            solid("M50 42Q66 26 96 32V52H50Z", Self.leaf, Self.leafShade, dx: 0, dy: 3); c.box(0, 44, 96, 18, 2, 0x1fa6d0); c.box(0, 56, 96, 14, 2, 0x5fd6e2); c.line("M0 68Q24 62 48 68Q72 74 96 67", white, 3); solid("M0 70Q24 64 48 70Q72 76 96 69V84Q48 92 0 84Z", 0xfbe7b8, 0xdcbd7c, dx: 0, dy: 3)
            c.line("M20 84Q16 56 26 30", Self.bark, 4.4); for t in [-85, -50, -12, 32, 74, 112] as [Double] { let k = c.about(26, 30, turn: t); k.shape("M26 30Q38 15 52 25Q40 23 26 30Z", Self.leaf); k.line("M27 29Q39 18 50 24.5", Self.leafShade, 1.2) }; c.dot(24, 34, 2.8, 0x7c5636); c.dot(29, 34, 2.8, 0x7c5636)
            c.line("M66 84L62 54", 0xe4ddc8, 2.4); solid("M44 60Q50 44 62 45Q76 47 80 62Q62 52 44 60Z", Self.red, Self.redShade); c.shape("M53 56Q56 47 62 45Q64 50 63 55Z", white); c.line("M52 84L70 80L78 74", 0x3d7fd0, 4)

        case .wuzhizhou:
            c.box(0, 40, 96, 20, 2, 0x1fa6d0); solid("M12 58Q16 34 40 30Q62 18 84 40Q90 48 90 58Z", Self.leaf, Self.leafShade, dx: 3, dy: 3); solid("M8 60Q48 50 94 60Q48 68 8 60Z", 0xfbe7b8, 0xdcbd7c, dx: 0, dy: 2); for (x, y, r) in [(28, 40, 7), (46, 32, 7), (66, 34, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            c.box(0, 62, 96, 24, 4, 0x3fc6dc); c.line("M0 63Q24 58 48 63Q72 68 96 62", white, 2.4); for (x, k) in [(14, 0xef7ba5), (24, 0xf2a03a), (78, 0xa678d8), (88, 0xef7ba5)] as [(CGFloat, UInt32)] { c.line("M\(x) 86V76M\(x) 82L\(x - 4) 77M\(x) 81L\(x + 4) 75", k, 3) }
            // Fish over the reef.
            for (x, y, k) in [(44, 74, 0xffc83d), (58, 80, 0xf2803a)] as [(CGFloat, CGFloat, UInt32)] { c.shape("M\(x - 8) \(y)Q\(x) \(y - 7) \(x + 6) \(y)L\(x + 11) \(y - 4)V\(y + 4)L\(x + 6) \(y)Q\(x) \(y + 7) \(x - 8) \(y)Z", k); c.line("M\(x) \(y - 3)V\(y + 3)", white, 1.8); c.dot(x - 4, y - 0.6, 1, dark) }

        case .orangeIsle:
            for (x, h) in [(6, 26), (18, 36), (70, 32), (83, 42)] as [(CGFloat, CGFloat)] { c.box(x, 50 - h, 10, h, 1, 0x8fb0c2); c.box(x, 50 - h, 7, h, 1, 0xb5cedb); c.line("M\(x + 2) \(56 - h)H\(x + 5)M\(x + 2) \(62 - h)H\(x + 5)M\(x + 2) \(68 - h)H\(x + 5)", white, 1.2) }; lake(50, 0x57b7e6, 0x3590c2); solid("M6 76Q20 62 48 62Q76 62 90 76Q48 86 6 76Z", grass, grassShade, dx: 0, dy: 3)
            // A mandarin tree in fruit.
            c.line("M48 78V52M48 64L38 54M48 62L58 52", Self.bark, 5); for (x, y, r) in [(48, 28, 18), (32, 40, 13), (64, 40, 13), (48, 44, 14)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }; for (x, y) in [(40, 22), (55, 26), (30, 40), (46, 36), (63, 38), (38, 48), (56, 48), (70, 46)] as [(CGFloat, CGFloat)] { ball(x, y, 4, 0xff9a2e, 0xd9741a) }; ball(24, 74, 3.4, 0xff9a2e, 0xd9741a); ball(68, 74, 3.4, 0xff9a2e, 0xd9741a)

        case .enshi:
            solid("M0 86V26L10 18L26 22L34 34L32 86Z", 0xb5a68c, 0x857862); solid("M96 86V20L84 12L70 18L64 30L66 86Z", 0xb5a68c, 0x857862); c.line("M4 36H28M2 50H30M4 64H30M70 32H92M68 48H94M68 62H92", 0x857862, 1.8)
            // One thin pillar, taller than all beside it.
            solid("M42 86L44 50L42 34L45 12Q48 6 52 12L53 32L51 50L55 86Z", 0xc9bb9f, 0x958870, dx: 3); c.line("M44 24H51M44 40H51M45 56H51M44 70H53", 0x958870, 1.4); ball(48, 8, 5, Self.pine, Self.pineShade); cloud(26, 60, 5); cloud(72, 72, 5); for (x, y, r) in [(8, 17, 7), (24, 20, 7), (72, 16, 7), (88, 14, 7), (14, 84, 8), (34, 84, 7), (64, 84, 7), (84, 84, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }

        case .shennongjia:
            solid("M0 64Q12 24 32 32Q50 8 70 26Q90 26 96 62V84H0Z", 0x3f8f62, 0x2b6e49, dx: 0, dy: 3); cloud(22, 38, 6); cloud(76, 30, 6); for (x, y, h) in [(8, 82, 34), (22, 86, 44), (74, 86, 44), (89, 82, 34), (38, 66, 26), (60, 66, 26)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, h) }
            // A golden monkey of its forests.
            solid("M36 88Q34 68 48 66Q62 68 60 88Z", 0xe89a3a, 0xb96d1c); c.dot(48, 58, 11, 0xb96d1c); c.dot(48, 57, 10.4, 0xf0ab4a); c.oval(44.6, 57, 4.4, 5, 0x9fd0e6); c.oval(51.4, 57, 4.4, 5, 0x9fd0e6); c.oval(48, 62, 4.6, 3.4, 0xf6d9c0); c.dot(44.6, 56.6, 1.6, dark); c.dot(51.4, 56.6, 1.6, dark); c.line("M46.4 63Q48 64.4 49.6 63", dark, 1.1)

        case .laoshan:
            solid("M0 72L6 40L20 26L30 34L42 10L58 16L68 34L82 28L96 52V74H0Z", 0xb9b4a8, 0x8a8578, dx: 7, dy: 0); c.line("M14 40L10 56M40 20L36 38M54 26L60 44M80 38L84 54", 0x8a8578, 2); for (x, y, r) in [(20, 58, 8), (34, 50, 7), (76, 58, 8), (62, 56, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            temple(48, 68, 18, 0xc8473b, roof, roofShade); lake(68, 0x3a9fcb, 0x2378a0); c.line("M0 72Q12 66 24 72Q36 78 48 72Q60 66 72 72Q84 78 96 71", white, 3); solid("M8 80Q12 70 22 72Q30 74 30 82Z", 0xb9b4a8, 0x8a8578, dx: 3); solid("M70 82Q74 74 82 76Q88 78 88 83Z", 0xb9b4a8, 0x8a8578, dx: 3)

        case .yandang:
            solid("M4 86L8 34Q10 20 22 20Q34 22 36 40L40 86Z", 0x9a9484, 0x716b5c, dx: 6, dy: 0); solid("M56 86L60 34Q62 12 74 12Q88 14 90 36L94 86Z", 0x9a9484, 0x716b5c, dx: 6, dy: 0); c.line("M14 34L12 56M28 40L30 62M68 26L66 50M82 32L84 58", 0x716b5c, 2.2); c.line("M48 28Q47 54 48 78", 0xbfe6f2, 6); c.line("M47 30Q46 54 47 76", white, 2.4)
            solid("M20 84Q28 74 48 74Q68 74 76 84Q48 92 20 84Z", jade, jadeShade, dx: 0, dy: 2); c.oval(48, 78, 9, 2.4, white); for (x, y, r) in [(16, 20, 7), (28, 24, 6), (68, 14, 7), (81, 16, 7), (8, 84, 7), (88, 84, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            // Wild geese, which gave it its name.
            for (x, y) in [(36, 14), (46, 8), (50, 18)] as [(CGFloat, CGFloat)] { c.line("M\(x - 5) \(y - 2)Q\(x - 2) \(y - 3) \(x) \(y)Q\(x + 2) \(y - 3) \(x + 5) \(y - 2)", 0x4d443a, 1.8) }

        case .daming:
            lake(58, 0x57b7c6, 0x35909f); c.line("M24 62V40M34 62V40M62 62V40M72 62V40", Self.red, 3); c.box(22, 58, 52, 6, 1, 0xc9ced1); c.line("M36 62V42M48 62V42M60 62V42", Self.red, 3); eaves(48, 43, 36, 12, roof, roofShade); c.box(38, 24, 20, 8, 0, Self.red); eaves(48, 26, 22, 12, roof, roofShade); c.line("M48 14V8", roofShade, 2.6)
            c.line("M88 66Q90 40 84 24", Self.bark, 3.6); for (x, y) in [(94, 50), (90, 44), (82, 50), (76, 46)] as [(CGFloat, CGFloat)] { c.line("M84 22Q\(x) 24 \(x) \(y)", Self.leaf, 3.4) }; ball(84, 22, 7, Self.leaf, Self.leafShade)
            // Lotus on every side.
            for (x, y) in [(14, 74), (34, 81), (62, 77), (82, 80)] as [(CGFloat, CGFloat)] { c.oval(x, y + 2, 9, 3, Self.leafShade); c.oval(x, y + 1.4, 9, 2.8, Self.leaf); for t in [-42, 0, 42] as [Double] { c.about(x, y + 1, turn: t).oval(x, y - 5, 2.8, 6, t == 0 ? 0xffc2d8 : 0xf28ab2) } }

        case .potatso:
            solid("M0 48Q24 24 48 36Q74 22 96 46V60H0Z", 0x5f9f74, 0x3f7a55, dx: 0, dy: 3); for (x, h) in [(8, 28), (20, 34), (32, 26), (44, 32), (58, 27), (70, 34), (84, 29)] as [(CGFloat, CGFloat)] { fir(x, 58, h) }; lake(56, 0x4a9fc0, 0x2f7896); for x in [14, 26, 38, 64, 78] as [CGFloat] { c.shape("M\(x - 3) 60H\(x + 3)L\(x) 72Z", 0x3a86a6) }
            solid("M0 76Q30 68 60 76Q80 80 96 74V84Q48 92 0 84Z", 0xc9c05a, 0x9c9238, dx: 0, dy: 3); c.line("M10 86L40 78L70 80L92 72", 0x714425, 5); c.line("M10 84.6L40 76.6L70 78.6L92 70.6", 0xb9895a, 3)
            solid("M22 80V72Q22 67 28 67H38L42 62L47 64L45 69L42 70V80H39V74H26V80Z", 0x4a3a34, 0x2f2420, dx: 2); c.line("M42 62L41 58M46 63L48 59", 0xe8dcbc, 1.6)
        default: break
        }
    }
}
