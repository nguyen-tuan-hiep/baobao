import SwiftUI

/// Explore's mountain ranges, forests, deserts and rivers: each is its own, though the map shows several at once.
extension ExploreArt {
    func drawLands(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        func fir(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ lit: UInt32 = ExploreArt.pine, _ shade: UInt32 = ExploreArt.pineShade, snow: Bool = false) {
            c.line("M\(x) \(y)V\(y - 6 * k)", Self.bark, 2.4 * k)
            for (t, h) in [(-5, 8), (-12, 6.5), (-19, 5)] as [(CGFloat, CGFloat)] {
                solid("M\(x) \(y + (t - 11) * k)L\(x + h * k) \(y + t * k)H\(x - h * k)Z", lit, shade, dx: 2.4 * k, dy: 0)
                if snow { c.shape("M\(x) \(y + (t - 11) * k)L\(x + h * 0.62 * k) \(y + (t - 4.2) * k)Q\(x) \(y + (t - 7) * k) \(x - h * 0.62 * k) \(y + (t - 4.2) * k)Z", 0xf7fbff) }
            }
        }
        let snow: UInt32 = 0xf7fbff, snowShade: UInt32 = 0xc3d9ea, water: UInt32 = 0x4fb3dc, waterShade: UInt32 = 0x2f8fbd

        switch self {
        case .himalaya:
            // Ice to the foot, and a line of prayer flags.
            solid("M0 88L20 40L30 52L40 88Z", 0xa9c3da, 0x7f9dba, dx: 9, dy: 0); solid("M56 88L74 32L84 46L96 88Z", 0xa9c3da, 0x7f9dba, dx: 9, dy: 0)
            c.shape("M20 40L30 52L25 58L20 53L13 57Z", snow); c.shape("M74 32L84 46L79 54L74 47L67 54Z", snow)
            solid("M12 88L32 46L38 50L50 10L62 42L67 39L86 88Z", 0x8fb0cd, 0x6486a8, dx: 17, dy: 0)
            c.shape("M50 10L62 42L67 39L73 55L65 50L60 60L53 46L47 62L40 54L33 62L28 54L32 46L38 50Z", snow); c.shape("M50 10L62 42L67 39L73 55L65 50L60 60L54 44Z", snowShade)
            solid("M0 88Q24 76 50 82Q76 76 96 88Z", 0x9b8f80, 0x786d60, dx: 0, dy: 2)
            c.line("M8 84V58M88 84V58", 0x7a5a3c, 2.2); c.line("M8 59Q48 82 88 59", 0xf3ead8, 1.3)
            for (i, hex) in ([0x2f7fd6, 0xffffff, 0xd9483b, 0x3f9f5a, 0xffc83d, 0x2f7fd6, 0xffffff, 0xd9483b, 0x3f9f5a] as [UInt32]).enumerated() {
                let t = (CGFloat(i) + 0.9) / 9.8, x = 8 + 80 * t, y = 59 + 46 * t * (1 - t)
                c.box(x - 3, y, 6, 7, 0.6, hex)
            }

        case .tianshan:
            // Snow, a belt of spruce, a meadow with its flowers.
            solid("M0 76L18 36Q21 32 25 37L33 48L52 16Q55 12 59 17L74 42L81 34Q84 31 87 36L96 54V76Z", 0x7d9fb8, 0x5a7d98, dx: 8, dy: 0)
            c.shape("M18 36Q21 32 25 37L33 48L52 16Q55 12 59 17L74 42L81 34Q84 31 87 36L92 46L86 45L82 50L76 46L70 54L62 42L56 50L49 38L40 54L33 54L27 48L22 52L14 46Z", snow)
            solid("M0 70Q24 56 50 64Q76 54 96 64V88H0Z", 0x4a9a52, 0x357a40, dx: 0, dy: 3)
            for (x, y, k) in [(8, 76, 0.9), (22, 74, 1.05), (36, 77, 0.95), (62, 76, 1), (76, 74, 1.1), (89, 77, 0.95)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, k, 0x24795c, 0x175642) }
            solid("M0 78Q28 70 52 78Q76 72 96 78V88H0Z", 0x9bd25a, 0x74ad3f, dx: 0, dy: 3)
            for (x, y, hex) in [(10, 83, 0xffc83d), (24, 80, 0xffffff), (38, 84, 0xffc83d), (54, 83, 0xf08ab4), (68, 80, 0xffc83d), (84, 83, 0xffffff)] as [(CGFloat, CGFloat, UInt32)] { c.dot(x, y, 1.7, hex) }

        case .kunlun:
            // Bare brown rock, and a glacier winding down.
            solid("M0 88L22 38Q27 32 32 38L54 88Z", 0xb08a66, 0x8a6746, dx: 11, dy: 0); c.shape("M22 38Q27 32 32 38L39 54L33 51L28 57L22 51L15 54Z", snow)
            solid("M22 88L54 20Q59 13 64 20L96 84V88Z", 0xc39a72, 0x94704e, dx: 15, dy: 0)
            c.shape("M54 20Q59 13 64 20L78 48L71 45L67 53L61 46L42 46Z", snow); c.shape("M61 15Q63 17 64 20L78 48L71 45L67 53L63 44Z", snowShade)
            solid("M46 42H63Q66 54 56 62Q48 70 56 78L62 88H34L36 78Q36 64 46 56Q51 50 46 42Z", 0xd9eefa, 0xa5cde4, dx: 5, dy: 0)
            c.line("M52 48Q56 56 48 62Q42 70 46 84", 0x9cc6df, 1.8); c.line("M40 72H45M50 60L55 57M52 76L48 78", 0x9cc6df, 1.5)
            for (x, y, r) in [(12, 84, 5), (22, 86, 3.6), (76, 84, 6), (88, 86, 4)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0x9b7b5c, 0x755a40) }

        case .qilian:
            // A long white wall, and sheep below it.
            solid("M0 62V44L10 34L19 42L32 26L42 38L56 22L68 38L78 29L96 46V62Z", 0x8ba3c4, 0x667fa3, dx: 5, dy: 0)
            c.shape("M0 44L10 34L19 42L32 26L42 38L56 22L68 38L78 29L96 46V51L88 46L82 50L76 42L69 49L62 41L55 47L50 38L43 48L36 40L29 48L21 46L13 51L8 45L0 50Z", snow)
            solid("M0 60Q30 50 58 58Q80 52 96 58V88H0Z", 0xb9cf5c, 0x93aa40, dx: 0, dy: 3); solid("M0 72Q34 62 62 72Q82 66 96 72V88H0Z", 0xd8cf63, 0xb3a843, dx: 0, dy: 3)
            func sheep(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                var s = c; s.translateBy(x: x, y: y); s.scaleBy(x: k, y: k)
                s.line("M-5 0V6M-2 1V6M3 1V6M6 0V6", 0x4b4038, 1.7)
                s.oval(0, -2, 9, 6, 0xd5cdbd)
                for (a, b) in [(-5, -4), (0, -6), (5, -4), (-3, -1), (3, -1)] as [(CGFloat, CGFloat)] { s.dot(a, b, 4, 0xfffdf6) }
                s.oval(-10, -5, 3.2, 4, 0x4b4038); s.dot(-9, -8.4, 2.4, 0xfffdf6)
            }
            sheep(28, 66, 0.72); sheep(76, 66, 0.7); sheep(50, 72, 0.95); sheep(24, 80, 1.1); sheep(78, 81, 1.15)

        case .qinling:
            // Green upon green, with mist between.
            solid("M0 88V40L14 28L26 36L44 14Q48 10 52 15L66 34L78 24L96 42V88Z", 0x9cc9bd, 0x7fb0a4, dx: 6, dy: 0)
            c.shape("M0 54Q18 46 34 53Q52 46 68 54Q84 48 96 54V62H0Z", 0xeaf5f2)
            solid("M0 88V60L12 48L24 56L36 40Q39 37 43 41L58 60L74 44L86 54L96 50V88Z", 0x5fa98a, 0x478b6e, dx: 6, dy: 0)
            c.shape("M0 70Q22 62 42 70Q62 62 80 70Q90 66 96 69V77H0Z", 0xeaf5f2)
            solid("M0 88V76Q14 64 28 72Q46 60 60 74Q78 62 96 74V88Z", 0x3b8a58, 0x2a6a42, dx: 0, dy: 3)
            for (x, y, k) in [(10, 87, 0.72), (24, 88, 0.85), (72, 88, 0.85), (87, 87, 0.75)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, k) }

        case .hengduan:
            // Ranges side by side, a river in each cleft.
            c.shape("M6 88V48Q20 36 32 42Q48 30 64 42Q78 36 90 48V88Z", 0x3f7d68)
            for (x, hex) in [(33, water), (63, 0x49a89a)] as [(CGFloat, UInt32)] { solid("M\(x - 1) 40Q\(x + 4) 54 \(x - 1) 64Q\(x - 5) 76 \(x - 7) 88H\(x + 9)Q\(x + 7) 76 \(x + 5) 66Q\(x + 8) 52 \(x + 2) 40Z", hex, waterShade, dx: 2, dy: 0) }
            for (x, top, lit, shade) in [(16, 26, 0x6fae7c, 0x4d8a5e), (48, 12, 0x7db585, 0x569267), (80, 22, 0x6fae7c, 0x4d8a5e)] as [(CGFloat, CGFloat, UInt32, UInt32)] {
                solid("M\(x - 16) 88Q\(x - 12) 56 \(x - 3) \(top + 2)Q\(x) \(top - 3) \(x + 3) \(top + 2)Q\(x + 12) 56 \(x + 16) 88Z", lit, shade, dx: 8, dy: 0)
                c.shape("M\(x - 3) \(top + 2)Q\(x) \(top - 3) \(x + 3) \(top + 2)Q\(x + 6) \(top + 11) \(x + 8.5) \(top + 20)L\(x + 3) \(top + 15)L\(x) \(top + 21)L\(x - 4) \(top + 15)L\(x - 8.5) \(top + 20)Q\(x - 6) \(top + 11) \(x - 3) \(top + 2)Z", snow)
            }
            for (x, y, r) in [(8, 84, 5), (20, 86, 4), (44, 85, 4.5), (54, 86, 4), (76, 86, 4), (88, 84, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .khingan:
            // Autumn: larches gone orange, birches gone gold.
            solid("M0 70Q20 44 46 56Q72 40 96 64V88H0Z", 0xc98f45, 0xa26d30, dx: 0, dy: 3); c.oval(48, 85, 47, 4, 0xa9812f)
            for (x, y, k) in [(12, 82, 1.6), (36, 79, 1.9), (62, 79, 1.75), (86, 82, 1.6)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, k, 0xe5862f, 0xbb5f1f) }
            for (x, top) in [(24, 32), (49, 24), (74, 30)] as [(CGFloat, CGFloat)] {
                for (a, b, r) in [(-6, 14, 8), (6, 12, 8.5), (0, 3, 9), (-5, 24, 6.5), (6, 23, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x + a, top + b, r, 0xffd044, 0xe5a820) }
                c.line("M\(x) 86V\(top + 8)M\(x) \(top + 26)L\(x + 6) \(top + 18)M\(x) \(top + 32)L\(x - 6) \(top + 24)", 0xfaf7ef, 3.4)
                for y in stride(from: top + 30, to: 84, by: 9) { c.line("M\(x - 1.5) \(y)H\(x + 0.6)M\(x + 0.3) \(y + 4.5)H\(x + 1.6)", 0x3a3532, 1.3) }
            }

        case .changbai:
            // The volcano's broken rim over a wood deep in snow.
            solid("M0 76L28 34L36 30L42 36L50 33L58 37L66 29L72 34L96 72V76Z", 0x8d9fb4, 0x687c93, dx: 8, dy: 0)
            c.shape("M28 34L36 30L42 36L50 33L58 37L66 29L72 34L84 53L76 49L71 57L63 48L56 56L49 47L42 56L35 48L28 56L23 48L15 54Z", snow)
            solid("M0 72Q26 60 50 68Q74 60 96 70V88H0Z", 0xeaf3fa, 0xc3d6e6, dx: 0, dy: 3)
            for (x, y, k) in [(32, 76, 1.05), (64, 76, 1.05), (12, 83, 1.45), (84, 83, 1.5), (48, 86, 1.6)] as [(CGFloat, CGFloat, CGFloat)] { fir(x, y, k, snow: true) }
            c.shape("M0 84Q24 78 48 84Q72 79 96 84V88H0Z", 0xffffff)
            for (x, y) in [(14, 20), (30, 12), (50, 20), (68, 12), (84, 22)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.6, 0xb9d3e6) }

        case .banna:
            // The white stupas of the Dai among palms.
            solid("M0 74Q18 46 44 56Q72 42 96 68V88H0Z", 0x3f9f5a, 0x2b7a44, dx: 0, dy: 3)
            for (x, y, r) in [(6, 72, 9), (30, 66, 9), (68, 64, 10), (90, 72, 9)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, 0x2f8a4e, 0x1f6b3a) }
            func stupa(_ x: CGFloat, _ foot: CGFloat, _ k: CGFloat) {
                var s = c; s.translateBy(x: x, y: foot); s.scaleBy(x: k, y: k)
                s.solid("M-12 0V-6H12V0Z", 0xfbf6ea, 0xd9cfba, dx: 4, dy: 0)
                s.solid("M-10 -6Q-9 -14 -5 -18Q-6 -24 -2.500 -28L0 -50L2.500 -28Q6 -24 5 -18Q9 -14 10 -6Z", 0xfbf6ea, 0xd9cfba, dx: 4, dy: 0)
                s.line("M-9 -9H9M-5 -18H5M-3 -27H3", Self.gold, 2); s.line("M0 -36V-54", Self.goldShade, 1.8); s.dot(0, -54, 2, Self.gold)
            }
            stupa(35, 80, 0.66); stupa(61, 80, 0.66); stupa(48, 84, 1.12)
            func palm(_ x: CGFloat, _ y: CGFloat, _ lean: CGFloat) {
                c.line("M\(x - lean) 86Q\(x - lean * 0.2) 62 \(x) \(y)", 0x9a6b41, 3.6)
                for (a, b) in [(-17, 8), (-15, -5), (-5, -13), (8, -12), (16, -3), (16, 10)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y)Q\(x + a * 0.55) \(y + b * 0.5 - 6) \(x + a) \(y + b)", b > 0 ? 0x2f8a4e : 0x58b85c, 4) }
                c.dot(x - 2, y + 3, 2.4, 0x7a4a2a); c.dot(x + 2.4, y + 3, 2.4, 0x7a4a2a)
            }
            palm(18, 36, 6); palm(79, 32, -5)
            c.oval(48, 86, 46, 3, 0x7cc455)

        case .taklamakan:
            // Dunes without end, and a caravan along a crest.
            c.dot(74, 22, 10, 0xffe9a8); c.dot(74, 22, 7.5, 0xffc83d)
            solid("M0 66Q24 38 44 46Q62 54 96 48V88H0Z", 0xe9bd70, 0xc9964a, dx: 0, dy: 0); c.shape("M44 46Q62 54 96 48V70H58Q44 60 44 46Z", 0xcf9d52)
            func camel(_ x: CGFloat, _ y: CGFloat) {
                let hair: UInt32 = 0x7b4a24
                c.line("M\(x - 4) \(y - 5)V\(y)M\(x - 2) \(y - 5)V\(y)M\(x + 3) \(y - 5)V\(y)M\(x + 5) \(y - 5)V\(y)", hair, 1.3)
                c.shape("M\(x - 6) \(y - 4.5)Q\(x - 6) \(y - 8) \(x - 3.5) \(y - 9)Q\(x - 2) \(y - 13) \(x - 0.5) \(y - 9)Q\(x + 1) \(y - 8) \(x + 2) \(y - 9)Q\(x + 3.5) \(y - 13) \(x + 5) \(y - 8.5)Q\(x + 7) \(y - 7) \(x + 6) \(y - 4.5)Z", hair)
                c.line("M\(x - 5.5) \(y - 6)Q\(x - 9.5) \(y - 6) \(x - 9) \(y - 12)H\(x - 11.5)", hair, 2); c.box(x - 1.6, y - 9.4, 3.6, 4, 0.8, Self.red)
            }
            solid("M0 88V76Q22 58 48 62Q72 66 96 60V88Z", 0xf6d592, 0xdcae62, dx: 0, dy: 0); c.shape("M48 62Q72 66 96 60V88H66Q46 78 48 62Z", 0xdfb267)
            for (x, y) in [(16, 69), (35, 64), (54, 64), (73, 65.5)] as [(CGFloat, CGFloat)] { camel(x, y) }
            solid("M0 88Q20 72 40 76Q52 79 62 88Z", 0xffe4a8, 0xe3b76c, dx: 0, dy: 0); c.line("M8 84Q22 77 36 80M68 74Q78 80 92 78M66 80Q78 86 92 84", 0xcb9a50, 1.3)

        case .yangtze:
            // Wide and blue from the mountains down, with a sailing junk.
            solid("M0 62L14 30Q18 24 22 30L36 52L42 62Z", 0x6fa98f, 0x4f8a70, dx: 8, dy: 0); solid("M52 62L70 24Q75 17 80 24L96 50V62Z", 0x6fa98f, 0x4f8a70, dx: 8, dy: 0); solid("M28 58L42 36Q46 31 50 36L64 58Z", 0x9cc9bd, 0x7fb0a4, dx: 6, dy: 0)
            c.shape("M0 56H96V88H0Z", Self.leaf); c.shape("M0 56Q20 52 40 57L44 62L0 74Z", Self.leafShade)
            solid("M42 56H52Q58 62 44 66Q24 70 0 76V88H96V76Q84 72 74 67Q62 62 52 56Z", water, waterShade, dx: 0, dy: 2)
            c.line("M12 80H24M72 76H84M66 84H80M30 84H38", 0xc6ebfa, 1.8)
            for (x, y, r) in [(86, 62, 7), (76, 62, 5), (8, 66, 6), (19, 63, 5)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            c.line("M44 74V36M58 74V46", 0x6b4327, 1.8)
            solid("M42 38Q32 50 30 68H43Z", 0xd9703b, 0xb3532a, dx: 2, dy: 0); solid("M45 37Q56 46 56 68H45Z", 0xe98a4c, 0xc4622f, dx: 3, dy: 0); solid("M59 48Q68 56 68 68H59Z", 0xe98a4c, 0xc4622f, dx: 2, dy: 0)
            c.line("M36 48H42M33 57H43M46 46H52M46 56H55M60 58H66", 0x9a4422, 1.2)
            solid("M26 71H72L66 81H33Z", 0x9a6238, 0x734524, dx: 3, dy: 0); c.line("M27 72H71", 0xd9a45e, 2)

        case .yellowRiver:
            // Loess cut in steps, and water of the same colour.
            solid("M0 64V34Q4 26 14 27H30Q36 28 38 36L49 74H0Z", 0xe3b066, 0xb98443, dx: 6, dy: 0); solid("M47 74L58 30Q61 22 70 22H88Q96 24 96 32V74Z", 0xe3b066, 0xb98443, dx: 6, dy: 0)
            c.line("M0 42H38M0 52H41M56 38H94M54 49H94", 0xa97636, 1.8); c.line("M12 28V41M26 43V51M72 23V37M84 39V48M64 50V60", 0xc08c49, 1.6)
            for (x, y) in [(8, 26), (22, 26), (70, 21), (84, 22)] as [(CGFloat, CGFloat)] { ball(x, y - 2, 4, 0x8fae4a, 0x6c8a34) }
            solid("M40 54H54Q56 60 70 63Q86 67 96 70V88H0V72Q18 68 32 63Q42 59 40 54Z", 0xe9b13c, 0xc98d22, dx: 0, dy: 2)
            c.line("M4 78Q12 73 20 78T36 78M58 74Q65 70 72 74T86 74M8 85Q16 81 24 85T40 85M62 84Q70 80 78 84T92 84", 0xffe09a, 2)
            // A raft of blown-up sheepskins, as they cross it.
            for x in stride(from: 32 as CGFloat, through: 64, by: 8) { c.oval(x, 79, 4.6, 4, 0xb98a5a); c.oval(x - 0.8, 78, 3.4, 2.6, 0xe0b98a) }
            c.box(27, 72.500, 42, 3, 1, 0x8a5a35)
            c.line("M56 72L68 50", 0x6b4327, 1.8); solid("M43 72Q42 60 48 58Q54 60 54 72Z", 0x2f6fae, 0x214f80, dx: 3, dy: 0); c.line("M51 62L60 65", 0x2f6fae, 3)
            c.dot(48, 54, 4.2, 0xf0c49a); c.shape("M41 53Q48 45 55 53Z", 0xf3e2b0)

        case .huangpu:
            // The old bank and the new, a bend of water between.
            func block(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ lit: UInt32, _ shade: UInt32) { solid("M\(x) 64V\(y)H\(x + w)V64Z", lit, shade, dx: 3, dy: 0) }
            block(0, 40, 13, 0xe9d5ab, 0xc4ab7c); block(14, 34, 12, 0xdcc294, 0xb79a68); block(27, 42, 12, 0xe9d5ab, 0xc4ab7c)
            c.shape("M14 34L20 24L26 34Z", 0x4f9a86); c.box(4, 32, 5, 8, 0, 0xdcc294); c.shape("M3 32L6.500 26L10 32Z", 0x4f9a86)
            for x in [3, 8, 17, 22, 30, 35] as [CGFloat] { c.line("M\(x) 46V58", 0x8f7648, 1.7) }
            block(74, 18, 10, 0x6fa6d6, 0x4b7fb0); block(85, 26, 11, 0x8cbbe2, 0x6393bf); block(66, 34, 8, 0x8cbbe2, 0x6393bf); c.shape("M74 18L79 8L84 18Z", 0x6fa6d6)
            c.line("M77 24V60M81 24V60M88 32V60M92 32V60", 0xd3ebfb, 1.2)
            c.line("M55 64V12", 0x8b94a0, 2); c.line("M50 64L55 46L60 64", 0x8b94a0, 2.2); ball(55, 46, 6.5, 0xe2557f, 0xb53760); ball(55, 28, 4.4, 0xe2557f, 0xb53760); c.dot(55, 18, 2, 0xe2557f)
            c.shape("M0 62Q24 58 48 63Q72 58 96 62V70H0Z", Self.leaf)
            solid("M0 68Q26 64 48 68Q72 72 96 66V88H0Z", water, waterShade, dx: 0, dy: 3); c.line("M6 75H18M76 73H90M8 84H20M74 84H86", 0xc6ebfa, 1.8)
            solid("M22 78H74L68 86H29Z", 0xf7f7f3, 0xc9ced3, dx: 3, dy: 0); c.line("M26 82.500H70", Self.red, 2); c.box(32, 72, 32, 6, 1.5, 0xffffff); c.box(38, 67, 18, 5, 1.5, 0xe8ecef)
            for x in stride(from: 36 as CGFloat, through: 60, by: 6) { c.dot(x, 75, 1.5, 0x2f6fae) }

        default: break
        }
    }
}
