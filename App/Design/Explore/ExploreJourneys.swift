import SwiftUI

/// Explore's old places and scenery: the last set.
extension ExploreArt {
    func drawJourneys(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let water: UInt32 = 0x4fb3dc, waterShade: UInt32 = 0x2f8fbd, foam: UInt32 = 0xc6ebfa, grey: UInt32 = 0x6c7681, greyShade: UInt32 = 0x4b545f
        func river(_ y: CGFloat) { solid("M0 \(y)Q24 \(y - 4) 48 \(y)Q72 \(y + 4) 96 \(y)V88H0Z", water, waterShade, dx: 0, dy: 4) }
        /// A roof with upturned ends, its ridge above `y`.
        func roof(_ x: CGFloat, _ y: CGFloat, half: CGFloat, rise: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - half) \(y)Q\(x - half * 0.7) \(y - 2) \(x - half * 0.55) \(y - rise)H\(x + half * 0.55)Q\(x + half * 0.7) \(y - 2) \(x + half) \(y)L\(x + half * 0.9) \(y + 3.5)H\(x - half * 0.9)Z", lit, shade, dx: 4, dy: 2)
        }
        func fir(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ lit: UInt32 = ExploreArt.pine, _ shade: UInt32 = ExploreArt.pineShade) {
            c.line("M\(x) \(y)V\(y - 6 * k)", Self.bark, 2.4 * k)
            for (t, h) in [(-5, 8), (-12, 6.5), (-19, 5)] as [(CGFloat, CGFloat)] { solid("M\(x) \(y + (t - 11) * k)L\(x + h * k) \(y + t * k)H\(x - h * k)Z", lit, shade, dx: 2.4 * k, dy: 0) }
        }

        switch self {
        case .qiaoCompound:
            c.oval(48, 85, 46, 3.5, 0xc9c2b2)
            for x in [2, 66] as [CGFloat] { solid("M\(x) 48H\(x + 28)V85H\(x)Z", 0x98a1a9, 0x757f88, dx: 4, dy: 0); roof(x + 14, 47, half: 18, rise: 9, grey, greyShade); c.line("M\(x + 3) 60H\(x + 24)M\(x + 3) 70H\(x + 24)M\(x + 3) 79H\(x + 24)", 0x838d96, 1.4) }
            solid("M26 36H70V85H26Z", 0xaab2b9, 0x828c95, dx: 5, dy: 0); roof(48, 35, half: 30, rise: 14, grey, greyShade); c.box(30, 19, 36, 3.4, 1.5, greyShade)
            c.box(33, 41, 30, 8, 1.5, 0x2c2a2e); c.line("M38 45H58", Self.gold, 2.6)
            c.shape("M35 85V62Q35 52 48 52Q61 52 61 62V85Z", 0x5d666f); c.shape("M38 85V63Q38 55 48 55Q58 55 58 63V85Z", 0x2c2326); c.line("M48 57V84", 0x5d4a44, 1.4); c.dot(45, 71, 1.5, Self.gold); c.dot(51, 71, 1.5, Self.gold)
            for (x, y) in [(10, 60), (22, 60), (74, 60), (86, 60), (31, 60), (65, 60)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y - 8)V\(y + 12)", 0xe0a22a, 1.4); c.oval(x, y, 5.4, 5.6, Self.redShade); c.oval(x - 1, y - 0.4, 4.4, 5.2, 0xee4a37); c.box(x - 2.6, y - 6.8, 5.2, 2, 0.6, Self.gold); c.box(x - 2.6, y + 4.8, 5.2, 2, 0.6, Self.gold) }

        case .shibaozhai:
            river(78)
            solid("M22 84L30 40Q34 20 48 20H88Q94 24 94 44L96 84Z", 0x9aa590, 0x737f6b, dx: 8, dy: 0)
            c.line("M74 34Q70 50 76 70M86 46Q82 60 88 78M68 60L70 78", 0x737f6b, 2.4)
            for (x, y, r) in [(88, 80, 8), (77, 83, 7), (16, 82, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            c.box(61, 12, 26, 9, 1, Self.marble); roof(74, 12, half: 17, rise: 7, grey, greyShade); ball(90, 20, 4.5, Self.leaf, Self.leafShade)
            for i in 0..<9 {
                let y = 83 - CGFloat(i) * 7.6, half = 21 - CGFloat(i) * 1.55
                c.box(44 - half * 0.78, y - 7.6, half * 1.56, 8, 0, 0xc23a2e); c.box(44 + half * 0.4, y - 7.6, half * 0.38, 8, 0, Self.redShade)
                if i > 0 { for k in [-1, 0, 1] as [CGFloat] { c.dot(44 + k * half * 0.42, y - 3, 1.5, 0xffe3a1) } }
                solid("M\(44 - half) \(y - 6)Q\(44 - half * 0.6) \(y - 7) \(44 - half * 0.55) \(y - 10)H\(44 + half * 0.55)Q\(44 + half * 0.6) \(y - 7) \(44 + half) \(y - 6)Z", grey, greyShade, dx: 3, dy: 1)
            }
            c.line("M44 12V5", Self.goldShade, 2); c.dot(44, 5, 2, Self.gold)
            c.box(34, 74, 20, 11, 1, 0xf4c646); c.shape("M39 85V80Q39 76 44 76Q49 76 49 80V85Z", 0x6a2a20)

        case .baidicheng:
            solid("M0 86V34Q10 22 20 32L36 86Z", 0x7fa797, 0x5c8676, dx: 6, dy: 0); solid("M60 86L78 26Q88 14 96 26V86Z", 0x7fa797, 0x5c8676, dx: 6, dy: 0)
            river(74)
            solid("M14 82Q18 54 46 48Q76 50 84 82Q48 90 14 82Z", Self.leaf, Self.leafShade, dx: 6, dy: 3)
            for x in [0, 10] as [CGFloat] { c.line("M\(x + 3) 73V82", 0xa99f8d, 2.6) }; c.line("M0 72Q12 66 24 71", 0xe5dcc8, 4)
            for (x, y, r) in [(24, 72, 6), (74, 72, 7), (66, 79, 6), (32, 80, 6)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            c.shape("M43 85L45 64H51L55 85Z", 0xe5dcc8); c.line("M44 80H53.500M44.500 75H52.500M45 70H51.500", 0xbfb49c, 1.3)
            solid("M28 46H68V65H28Z", 0xf7f1e4, 0xd5cab4, dx: 5, dy: 0); roof(48, 45, half: 27, rise: 9, grey, greyShade)
            solid("M37 26H59V37H37Z", 0xc9483a, Self.redShade, dx: 3, dy: 0); roof(48, 27, half: 18, rise: 10, grey, greyShade); c.box(41, 30, 14, 5, 1, 0xffe3a1)
            c.shape("M42 65V56Q42 51 48 51Q54 51 54 56V65Z", 0x7d2c22); for x in [33, 62] as [CGFloat] { c.dot(x, 56, 3.4, 0x8a5a35); c.dot(x, 56, 1.8, 0xffe3a1) }

        case .liuhePagoda:
            c.oval(48, 84, 46, 4, Self.leafShade); c.oval(48, 83, 46, 3.6, Self.leaf)
            let wood: UInt32 = 0xa8553a, woodShade: UInt32 = 0x7d3a26, eave: UInt32 = 0x5c5450, eaveShade: UInt32 = 0x403a37
            solid("M20 84L33 20H63L76 84Z", wood, woodShade, dx: 9, dy: 0)
            for i in 0..<12 {
                let y = 79 - CGFloat(i) * 5.1, half = 37 - CGFloat(i) * 1.45
                if i % 2 == 0 { for k in -2...2 { c.box(48 + CGFloat(k) * half * 0.27 - 1.8, y - 3.8, 3.6, 4.6, 0.6, 0xffdf9c) } }
                solid("M\(48 - half) \(y - 2)L\(48 - half * 0.72) \(y - 5.6)H\(48 + half * 0.72)L\(48 + half) \(y - 2)Q48 \(y + 1.2) \(48 - half) \(y - 2)Z", eave, eaveShade, dx: 7, dy: 0.6)
            }
            solid("M26 20Q40 14 46 5H50Q56 14 70 20Q48 24 26 20Z", eave, eaveShade, dx: 6, dy: 1); c.line("M48 6V0", Self.goldShade, 2.4); c.dot(48, 4, 2.6, Self.gold)
            ball(10, 78, 8, Self.leaf, Self.leafShade); ball(87, 77, 9, Self.leaf, Self.leafShade)

        case .huashanArt:
            solid("M2 82L6 26Q14 8 32 12Q48 2 64 10Q84 8 90 28L94 82Z", 0xe2c79c, 0xb89a6c, dx: 8, dy: 0)
            c.line("M12 30Q10 50 12 74M86 32Q88 52 86 72", 0xc9ab7c, 2.4); c.shape("M4 30Q12 8 32 11Q48 1 64 9Q86 8 91 30Q80 18 66 20Q50 10 34 22Q16 18 4 30Z", Self.leaf)
            let paint: UInt32 = 0xb5342a
            /// Arms raised and knees bent, as the painted people stand.
            func person(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                c.dot(x, y - 11 * k, 2.9 * k, paint); c.line("M\(x) \(y - 8 * k)V\(y + 2 * k)", paint, 4.4 * k)
                c.line("M\(x - 7.5 * k) \(y - 13 * k)V\(y - 6 * k)H\(x + 7.5 * k)V\(y - 13 * k)M\(x - 6 * k) \(y + 10 * k)L\(x - 7.5 * k) \(y + 3 * k)H\(x + 7.5 * k)L\(x + 6 * k) \(y + 10 * k)", paint, 2.6 * k)
            }
            person(48, 48, 1.5); person(24, 46, 0.95); person(72, 46, 0.95); person(21, 69, 0.75); person(75, 69, 0.75); person(36, 71, 0.6); person(60, 71, 0.6)
            c.dot(33, 30, 4.6, paint); c.dot(33, 30, 2.6, 0xe2c79c); c.dot(33, 30, 1.2, paint); c.dot(63, 30, 4.6, paint); c.dot(63, 30, 2.6, 0xe2c79c); c.dot(63, 30, 1.2, paint)
            river(80); c.line("M12 84H26M60 85H80", foam, 1.8)

        case .generalTomb:
            c.oval(48, 84, 47, 4.4, Self.leafShade); c.oval(48, 82.5, 47, 4.2, Self.leaf)
            for i in 0..<7 {
                let y = 72 - CGFloat(i) * 9, half = 42 - CGFloat(i) * 4.7
                solid("M\(48 - half) \(y + 10)L\(48 - half + 1.5) \(y)H\(48 + half - 1.5)L\(48 + half) \(y + 10)Z", 0xe0d3b6, 0xb3a583, dx: 7, dy: 0); c.line("M\(48 - half + 2) \(y + 0.8)H\(48 + half - 3)", 0xf2e9d3, 1.6)
                let n = 6 - i / 2; for k in 1..<n { let x = 48 - half + CGFloat(k) * 2 * half / CGFloat(n) + (i % 2 == 0 ? 0 : 3); c.line("M\(x) \(y + 3)V\(y + 8)", 0xb3a583, 1.3) }
            }
            c.box(42, 35, 12, 11, 1, 0x6f6450); c.box(44, 37, 8, 9, 0.6, 0x3a332a)
            for (x, t) in [(17, 7), (38, 4), (62, -4), (81, -7)] as [(CGFloat, Double)] { let g = c.about(x, 84, turn: t); g.solid("M\(x - 5) 84L\(x - 4) 64Q\(x) 60 \(x + 4) 64L\(x + 5) 84Z", 0xcabb99, 0x9b8d6e, dx: 3, dy: 0) }

        case .xiaoqikong:
            for (x, y, r) in [(13, 37, 12), (29, 30, 12), (47, 26, 13), (66, 30, 12), (83, 37, 12)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            solid("M0 64H96V88H0Z", 0x3fc6bf, 0x219f9c, dx: 0, dy: 4)
            c.shape("M0 70V50Q48 34 96 50V70Z", 0xb7b3a5)
            solid("M0 49Q48 32 96 49V56Q48 39 0 56Z", 0xddd8c8, 0xb7b3a5, dx: 0, dy: 3)
            for i in 0..<7 { let x = 9 + CGFloat(i) * 13, t = 57 - (3 - abs(CGFloat(i) - 3)) * 2.6; c.shape("M\(x - 4.8) 72V\(t + 4)Q\(x - 4.8) \(t - 1) \(x) \(t - 1)Q\(x + 4.8) \(t - 1) \(x + 4.8) \(t + 4)V72Z", 0x2b8f8b); c.line("M\(x - 4.8) 70V\(t + 4)Q\(x - 4.8) \(t - 1) \(x) \(t - 1)Q\(x + 4.8) \(t - 1) \(x + 4.8) \(t + 4)V70", 0x8b8778, 1.3) }
            c.line("M6 42Q2 50 6 58M90 42Q94 50 91 60", Self.leafShade, 2.6)
            c.line("M8 77H30M44 82H66M70 76H88", 0xb9f1ea, 2); ball(8, 83, 7, 0x8f9a86, 0x6b7664); ball(87, 83, 8, 0x8f9a86, 0x6b7664)

        case .firstBend:
            c.shape("M4 40Q4 12 48 12Q92 12 92 40Z", 0xffd59a); c.dot(66, 27, 8, 0xff8a3d); c.dot(66, 27, 5.5, 0xffb347)
            solid("M0 40Q20 28 38 36Q60 26 96 38V88H0Z", 0xa9bd58, 0x7f9540, dx: 0, dy: 6)
            c.shape("M0 53Q12 57 24 62L20 68Q10 62 0 59Z", 0x8fc9dd)
            solid("M96 42Q62 37 38 45Q8 55 18 70Q32 88 96 79V66Q60 72 48 64Q40 57 60 51Q76 47 96 48Z", 0x6db7d6, 0x3f93b8, dx: 0, dy: 2)
            c.line("M90 44.500Q62 42 42 49M26 62Q28 72 46 76M58 76Q76 77 92 73", 0xffc27a, 2.4); c.line("M70 45.500H82M34 70L44 73", 0xfff0d0, 1.8)
            for (x, y) in [(66, 60), (78, 56), (88, 60)] as [(CGFloat, CGFloat)] { c.oval(x, y, 5, 2.6, 0x8aa145) }
            for (x, y) in [(8, 74), (14, 80), (62, 56)] as [(CGFloat, CGFloat)] { c.oval(x, y, 3, 2, 0x3c332e) }

        case .bayanbulak:
            solid("M0 44L16 22L28 34L46 12L62 32L76 20L96 44Z", 0x9fb9cc, 0x7697af, dx: 5, dy: 0); c.shape("M46 12L54 22L49 25L45 21L38 24Z", 0xffffff); c.shape("M16 22L21 27L16 30L11 29Z", 0xffffff); c.shape("M76 20L84 29L77 28L71 25Z", 0xffffff)
            solid("M0 42Q48 34 96 42V88H0Z", 0x93c94f, 0x6ea437, dx: 0, dy: 5)
            c.line("M70 41Q40 44 54 49Q86 54 60 59Q14 62 34 70Q52 74 34 83", waterShade, 8.5); c.line("M70 40.5Q40 43 54 48Q86 53 60 58Q14 61 34 69Q52 73 34 82", water, 6.5); c.line("M58 48Q74 52 64 55M30 63Q26 66 36 69", foam, 1.8)
            c.oval(72, 82, 24, 6, waterShade); c.oval(72, 81, 24, 5.6, water); c.line("M52 83H60M84 84H91", foam, 1.6)
            solid("M58 76Q60 66 72 67Q86 64 92 70Q92 84 76 85Q60 86 58 76Z", 0xffffff, 0xcddbe4, dx: 3, dy: 3); c.line("M62 74Q54 64 60 56Q64 50 60 47", 0xcddbe4, 6); c.line("M61.500 74Q53.500 64 59.500 56Q63.500 50 59.500 47", 0xffffff, 4.6); c.shape("M58 44L50 49L58 50Z", 0xf0a62c); c.dot(59.5, 46.5, 3.6, 0xffffff); c.dot(58.6, 46, 1, 0x2b2622); c.line("M70 74Q80 76 88 72", 0xcddbe4, 2)

        case .koktokay:
            solid("M52 84L62 42Q70 28 82 38Q92 48 96 84Z", 0xb9a898, 0x8f7e70, dx: 6, dy: 0)
            solid("M10 84Q14 54 22 34Q30 8 44 8Q58 10 64 36Q72 60 74 84Z", 0xd6c6b4, 0xa59383, dx: 12, dy: 0)
            c.line("M30 32Q24 52 24 76M40 18Q36 46 37 78M50 22Q52 48 50 72", 0xb5a393, 2.4); c.line("M34 22Q28 36 26 48", 0xefe4d6, 2.4)
            fir(8, 80, 1); fir(88, 80, 1.1); fir(76, 82, 0.85); fir(20, 82, 0.8)
            river(80); c.line("M10 85H28M52 84H76", foam, 2); ball(40, 84, 4.5, 0xa9afb2, 0x7c8589); ball(48, 86, 3.5, 0xa9afb2, 0x7c8589)

        case .zandaForest:
            let clay: UInt32 = 0xe3b878, clayShade: UInt32 = 0xb88a4c
            solid("M0 84V44L8 36H18L24 28H38L44 34H54L60 26H74L80 36H90L96 44V84Z", 0xf0d3a2, 0xcda468, dx: 4, dy: 0)
            c.line("M6 46V72M14 42V72M32 34V60M50 40V60M66 32V60M84 42V72M92 48V72", 0xcda468, 1.8)
            /// A tower of clay, worn into storeys.
            for (x, t, w) in [(12, 42, 13), (84, 44, 13), (30, 26, 15), (66, 22, 15), (48, 38, 15)] as [(CGFloat, CGFloat, CGFloat)] {
                let h = (88 - t) / 4
                for (i, k) in [(3, 1), (2, 0.78), (1, 0.54), (0, 0.28)] as [(CGFloat, CGFloat)] { let y = t + i * h, r = w * k; solid("M\(x - r) \(y + h)L\(x - r + 1.6) \(y + 2)Q\(x - r + 2) \(y) \(x - r + 4) \(y)H\(x + r - 4)Q\(x + r - 2) \(y) \(x + r - 1.6) \(y + 2)L\(x + r) \(y + h)Z", clay, clayShade, dx: r * 0.5, dy: 0); c.line("M\(x - r + 2) \(y + h - 1)H\(x + r - 2)", clayShade, 1.3); if i > 0 { c.line("M\(x - r * 0.4) \(y + 3)V\(y + h - 4)", clayShade, 1.4) } }
            }
            solid("M0 88Q6 72 14 78Q22 66 32 78Q44 68 54 79Q64 68 74 78Q86 68 96 88Z", 0xf0cb8f, 0xc99a58, dx: 3, dy: 3)

        case .redLand:
            solid("M0 88V46Q26 24 54 34Q78 26 96 42V88Z", 0xc04a2c, 0x93321b, dx: 0, dy: 4)
            c.shape("M0 46Q26 24 54 34Q40 44 18 46Q8 48 0 54Z", 0x7dbb4a); c.shape("M54 34Q78 26 96 42V50Q78 40 46 46Q40 46 36 43Q46 40 54 34Z", 0xe56a3c)
            c.shape("M0 58Q20 46 44 50Q66 52 96 54V62Q64 60 40 62Q16 64 0 70Z", 0xf7e9cf); c.shape("M0 72Q20 62 48 64Q34 74 30 88H0Z", 0xf2c23e); c.shape("M50 64Q74 62 96 65V76Q72 72 40 80Q42 70 50 64Z", 0x69ab3f)
            c.line("M6 55Q24 48 42 50M52 38Q72 32 92 44M50 42Q72 37 94 48M42 82Q68 75 94 80M40 86Q66 80 94 85", 0x93321b, 1.5); c.line("M6 76Q16 70 32 68M6 82Q16 76 30 74", 0xd19a1c, 1.5); c.line("M52 69Q72 66 92 69M48 74Q70 69 92 73", 0x4c8a2b, 1.5)
            c.line("M66 48V30", Self.bark, 3.4); ball(66, 22, 11, Self.leaf, Self.leafShade); ball(57, 27, 7, Self.leaf, Self.leafShade); ball(75, 27, 7, Self.leaf, Self.leafShade)

        case .luoping:
            for (x, t, h) in [(14, 30, 15), (82, 28, 15), (34, 18, 17), (62, 20, 17), (48, 34, 14)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x - h) 62Q\(x - h * 0.7) \(t) \(x) \(t)Q\(x + h * 0.7) \(t) \(x + h) 62Z", 0x6fae7e, 0x4c8a60, dx: 5, dy: 0) }
            solid("M0 58Q24 50 48 56Q74 50 96 58V88H0Z", 0xffd633, 0xe0ac14, dx: 0, dy: 5)
            c.line("M0 66Q26 58 50 64Q74 60 96 66M0 76Q28 67 52 73Q76 69 96 76", 0x8fb83c, 2.4)
            for i in 0..<22 { let x = CGFloat((i * 37) % 92) + 2, y = 61 + CGFloat((i * 23) % 24); c.dot(x, y, 1.7, i % 3 == 0 ? 0xfff2a3 : 0xf2bd1d) }
            c.shape("M40 88Q46 76 44 66Q43 60 48 57Q47 62 50 68Q56 78 56 88Z", 0xe9c99a)
            c.box(66, 50, 12, 8, 0.6, 0xf7f1e4); c.shape("M64 51L68 45H76L80 51Z", greyShade); c.box(70, 53, 4, 5, 0.4, 0x6a5a4a)

        case .xiapu:
            c.dot(70, 20, 9, 0xff9a3d); c.shape("M0 38Q12 24 26 34Q40 22 56 38Z", 0x7e9cad)
            solid("M0 36H96V88H0Z", 0xf0b25c, 0xc98438, dx: 0, dy: 5); c.line("M62 41H78M64 46H76", 0xffe3b0, 2.2)
            c.line("M0 52Q24 44 44 54Q66 62 96 50M0 62Q22 54 42 64Q68 74 96 60M0 73Q22 65 44 75Q70 83 96 71", 0xa86a30, 2.6); c.line("M0 55Q24 47 44 57Q66 65 96 53M0 65Q22 57 42 67Q68 77 96 63", 0xffdb9c, 2)
            for (x, y) in [(6, 50), (15, 48), (24, 48), (33, 50), (72, 52), (81, 50), (90, 47)] as [(CGFloat, CGFloat)] { c.line("M\(x) \(y)V\(y - 20)", 0x5b4030, 1.9) }; c.line("M6 36L33 36M72 38L90 34", 0x5b4030, 1.4)
            solid("M36 74Q54 80 78 70Q76 80 66 82H46Q38 82 36 74Z", 0x6b4a38, 0x472f22, dx: 3, dy: 1); c.line("M70 76L84 48", 0x472f22, 2.2)
            solid("M52 74L54 60Q58 56 62 60L64 74Z", 0x3f6f9e, 0x2b5077, dx: 3, dy: 0); c.line("M61 62L74 66", 0x2b5077, 3); c.dot(58, 54, 3.8, 0xf2c49b); c.shape("M50 53L58 46L66 53Z", 0xe9c26a)

        case .jilinRime:
            c.oval(48, 82, 48, 6, 0xdcebf4)
            /// A tree of frost.
            func tree(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat) {
                c.line("M\(x) \(y)V\(y - 34 * k)M\(x) \(y - 14 * k)L\(x - 10 * k) \(y - 26 * k)M\(x) \(y - 18 * k)L\(x + 10 * k) \(y - 30 * k)", 0x8b98a8, 2.8 * k)
                for (a, b, r) in [(-12, -28, 8), (12, -31, 8), (0, -42, 10), (-8, -38, 8), (8, -40, 8), (0, -30, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x + a * k, y + b * k, r * k, 0xffffff, 0xbcd6ea) }
                c.line("M\(x - 12 * k) \(y - 24 * k)V\(y - 15 * k)M\(x - 6 * k) \(y - 26 * k)V\(y - 18 * k)M\(x + 12 * k) \(y - 27 * k)V\(y - 17 * k)M\(x + 6 * k) \(y - 26 * k)V\(y - 20 * k)", 0xe4f0f8, 2.2 * k)
            }
            tree(36, 71, 0.72); tree(64, 70, 0.78); c.dot(48, 16, 7, 0xffc38a)
            solid("M0 72Q24 64 48 70Q72 64 96 70V80Q72 76 48 82Q24 78 0 84Z", water, waterShade, dx: 0, dy: 3); c.line("M10 75H28M56 74H78", foam, 2)
            tree(20, 86, 0.98); tree(76, 86, 1); solid("M0 88Q14 78 28 84Q48 88 68 84Q84 78 96 88Z", 0xffffff, 0xcfe1ee, dx: 2, dy: 2)
            c.line("M44 68Q40 62 45 57Q50 52 46 46M54 67Q50 61 55 56Q58 52 55 47", 0xe8f3fa, 3)

        case .chaganLake:
            solid("M2 58Q20 44 48 44Q78 44 94 58Q98 78 78 84Q48 90 18 84Q-2 78 2 58Z", 0xe2f2fb, 0xaccfe4, dx: 2, dy: 5); c.line("M8 62L22 58L28 50M72 50L80 58L92 60M70 80L78 74", 0xbcdcee, 1.8)
            c.oval(50, 70, 28, 10, 0x8fbfd9); c.oval(50, 71.5, 25, 8, 0x1f6f9c)
            // A horse at the capstan, far off.
            c.line("M10 42V54M15 42V54M24 42V54M28 42V54", 0x5d3d28, 2.6); solid("M8 32Q18 28 30 32Q32 44 26 44H12Q6 42 8 32Z", 0x8a5a38, 0x633e26, dx: 3, dy: 2); solid("M26 36L32 18L36 16L44 26L40 30L36 27L32 40Z", 0x8a5a38, 0x633e26, dx: 2); c.line("M31 19L27 33M8 33Q3 38 5 46", 0x3a271b, 3); c.line("M30 36L78 40", 0xb98a52, 2.4)
            c.box(76, 28, 7, 26, 1.5, Self.bark); c.line("M68 34H92", Self.bark, 3.4); c.line("M79 50Q72 56 68 64", 0xc9a35e, 2)
            c.line("M26 70Q34 50 50 46M74 70Q66 50 50 46M34 74Q38 56 50 46M64 74Q60 56 50 46", 0x3c8f86, 1.5)
            /// A big carp, nose up.
            func fish(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ t: Double) { let g = c.about(x, y, turn: t); g.solid("M\(x - 15 * k) \(y)Q\(x - 6 * k) \(y - 10 * k) \(x + 7 * k) \(y - 4 * k)L\(x + 16 * k) \(y - 9 * k)L\(x + 13 * k) \(y)L\(x + 16 * k) \(y + 8 * k)L\(x + 7 * k) \(y + 4 * k)Q\(x - 6 * k) \(y + 9 * k) \(x - 15 * k) \(y)Z", 0x9aa9b3, 0x6c7d89, dx: 2, dy: 3 * k); g.line("M\(x - 7 * k) \(y - 5 * k)Q\(x - 4 * k) \(y) \(x - 7 * k) \(y + 5 * k)", 0x6c7d89, 1.6 * k); g.dot(x - 11 * k, y - 1 * k, 1.6 * k, 0x23292e); g.shape("M\(x - 2 * k) \(y - 6 * k)L\(x + 4 * k) \(y - 11 * k)L\(x + 5 * k) \(y - 4 * k)Z", 0x6c7d89) }
            fish(38, 66, 0.9, 62); fish(62, 66, 0.9, 118); fish(50, 58, 1.1, 84)
            c.line("M28 76Q50 84 72 76M32 70Q50 78 68 70", 0x3c8f86, 1.6); c.oval(50, 79, 20, 3, 0x1f6f9c)
        default: break
        }
    }
}
