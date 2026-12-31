import SwiftUI

/// Explore's food and drink: the second set.
extension ExploreArt {
    func drawTastes(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let china: UInt32 = 0xf8f6f0, chinaShade: UInt32 = 0xd6d2c6, blue: UInt32 = 0x2f62b5, steam: UInt32 = 0xc8d6dc

        switch self {
        case .xiaolongbao:
            let cane: UInt32 = 0xe3b670, caneShade: UInt32 = 0xb98743, dough: UInt32 = 0xfdf6e8, doughShade: UInt32 = 0xdccfb4
            solid("M4 60H92V80Q92 87 84 87H12Q4 87 4 80Z", cane, caneShade, dx: 11, dy: 0)
            c.line("M5 79H91M5 66H91", caneShade, 2)
            c.oval(48, 60, 44, 13, caneShade); c.oval(48, 59, 44, 13, cane); c.oval(48, 59.5, 38, 10, 0xb7d98a)
            for (x, y, k) in [(48, 48, 0.9), (25, 57, 1), (71, 57, 1), (48, 65, 1.1)] as [(CGFloat, CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k)
                b.solid("M-17 2Q-16 -12 -4 -16Q0 -19 4 -16Q16 -12 17 2Q12 9 0 9Q-12 9 -17 2Z", dough, doughShade)
                b.line("M0 -16Q-4 -10 -11 -7M-1 -16Q-3 -8 -5 -4M1 -16Q3 -8 5 -4M0 -16Q4 -10 11 -7", doughShade, 1.7)
            }
            c.line("M34 24Q30 19 34 14Q38 9 34 4M52 22Q48 17 52 12Q56 7 52 2M70 26Q66 21 70 16Q74 11 70 6", steam, 3)

        case .roujiamo:
            let bun: UInt32 = 0xf3d9a4, bunShade: UInt32 = 0xd0a768, meat: UInt32 = 0xa65433, meatShade: UInt32 = 0x7a3721
            solid("M8 66Q8 84 48 86Q88 84 88 66Z", bun, bunShade, dx: 8, dy: 3)
            solid("M5 60Q10 52 20 56Q30 50 42 55Q54 49 64 55Q78 50 91 60Q92 70 82 69Q70 75 58 70Q46 76 34 70Q20 75 10 69Q3 68 5 60Z", meat, meatShade, dx: 4, dy: 4)
            c.line("M16 63L24 60M34 65L44 61M56 66L66 61M74 65L82 62", 0xc97750, 2.4)
            for (x, y) in [(28, 68), (50, 70), (70, 69), (14, 67), (86, 66)] as [(CGFloat, CGFloat)] { c.oval(x, y, 4, 2.2, Self.leaf) }
            solid("M7 54Q6 28 48 26Q90 28 89 54Q70 47 48 49Q26 47 7 54Z", bun, bunShade, dx: 9, dy: 3)
            // The baked ring on the bun.
            c.line("M24 41Q30 33 48 33Q66 33 72 41", 0xc98a45, 3); c.line("M36 42Q48 38 60 42", 0xc98a45, 2.4); c.dot(48, 29.5, 1.8, 0xc98a45)

        case .mapoTofu:
            let oil: UInt32 = 0xd6452a, tofu: UInt32 = 0xfff6e2, tofuShade: UInt32 = 0xe4cfa6
            solid("M5 54H91Q88 78 66 84H30Q8 78 5 54Z", china, chinaShade, dx: 11, dy: 0); c.box(32, 82, 32, 6, 2, chinaShade)
            c.line("M12 64Q48 78 84 64", blue, 2.4)
            c.oval(48, 53, 43, 17, chinaShade); c.oval(48, 52, 43, 17, china); c.oval(48, 53, 38, 14, oil); c.oval(44, 51, 30, 9, 0xe8623a)
            for (x, y, t) in [(24, 48, -12), (40, 42, 8), (58, 43, -8), (73, 50, 14), (34, 56, 10), (51, 54, -6), (65, 59, 10)] as [(CGFloat, CGFloat, Double)] {
                let b = c.about(x, y, turn: t); b.box(x - 7, y - 4, 14, 10, 2, tofuShade); b.box(x - 7, y - 5, 14, 7, 2, tofu)
            }
            for (x, y) in [(31, 47), (48, 48), (66, 50), (43, 60), (58, 63), (22, 56)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2.2, 0x7a3a22) }
            for (x, y, t) in [(33, 41, 20), (50, 42, -30), (74, 45, 30), (28, 51, -20), (56, 57, 25), (45, 65, 0)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: t).box(x - 3, y - 1.3, 6, 2.8, 1.4, Self.leaf) }
            c.line("M34 26Q30 21 34 16Q38 11 34 6M60 26Q56 21 60 16Q64 11 60 6", steam, 3)

        case .crossingNoodles:
            let broth: UInt32 = 0xf6d58a
            solid("M2 48H70Q68 76 52 84H20Q4 76 2 48Z", china, chinaShade, dx: 9, dy: 0); c.box(20, 82, 32, 6, 2, chinaShade)
            c.line("M8 62Q14 68 20 63Q26 68 32 63Q38 68 44 63Q50 68 56 63Q60 66 65 61", blue, 2.4)
            c.oval(36, 47, 34, 13, chinaShade); c.oval(36, 46, 34, 13, china); c.oval(36, 47, 30, 10.5, broth)
            c.line("M12 48Q24 40 36 48Q48 55 60 46M16 52Q30 46 42 53M20 42Q34 38 46 44Q54 47 60 43", 0xfffdf4, 2.8)
            c.oval(46, 51, 6, 3, 0xf0a3a0); c.dot(28, 44, 2, Self.leaf); c.dot(38, 43, 2, Self.leaf); c.dot(52, 45, 2, Self.leaf); c.dot(24, 53, 2, Self.leaf)
            // What goes in the hot broth comes on its own plates.
            for (y, a, b) in [(82, 0xf08f8a, 0xd46b68), (62, 0xffd24d, 0xffffff)] as [(CGFloat, UInt32, UInt32)] {
                c.oval(80, y + 2, 16, 5.5, chinaShade); c.oval(80, y, 16, 5.5, china); c.oval(76, y - 1.5, 6.5, 3, b); c.oval(84, y - 1, 6, 3, a)
            }
            c.oval(80, 44, 14, 5, chinaShade); c.oval(80, 42, 14, 5, china); ball(76, 39, 4, Self.leaf, Self.leafShade); ball(83, 39, 4.5, Self.leaf, Self.leafShade)
            c.line("M24 26Q20 21 24 16Q28 11 24 6M44 26Q40 21 44 16Q48 11 44 6", steam, 3)

        case .mahua:
            let dough: UInt32 = 0xe59a3c, doughShade: UInt32 = 0xb56d1f, light: UInt32 = 0xf7c26b
            c.oval(48, 84, 42, 5, chinaShade); c.oval(48, 82.5, 42, 5, china)
            for (x, y, t) in [(34, 62, 72), (62, 62, 108), (48, 46, 90)] as [(CGFloat, CGFloat, Double)] {
                let b = c.about(x, y, turn: t - 90)
                for i in 0..<6 { let v = y - 34 + CGFloat(i) * 11 + (x == 48 ? 0 : 0); b.solid("M\(x - 9) \(v + 9)Q\(x - 10) \(v) \(x) \(v)Q\(x + 10) \(v) \(x + 9) \(v + 6)Q\(x + 4) \(v + 15) \(x - 4) \(v + 15)Q\(x - 9) \(v + 14) \(x - 9) \(v + 9)Z", i % 2 == 0 ? dough : 0xd98a30, doughShade, dx: 3, dy: 2); b.line("M\(x - 5) \(v + 9)Q\(x - 3) \(v + 3) \(x + 3) \(v + 3)", light, 2) }
            }
            for (x, y) in [(30, 50), (44, 34), (52, 58), (66, 52), (48, 22), (38, 70), (60, 72)] as [(CGFloat, CGFloat)] { c.oval(x, y, 1.9, 1.3, 0xfff3d0) }

        case .lambSkewers:
            let meat: UInt32 = 0xb4603a, meatShade: UInt32 = 0x864125, fat: UInt32 = 0xf6dba8
            c.box(4, 70, 88, 14, 3, 0x4c555e); c.box(4, 70, 88, 5, 2.5, 0x69747e); c.box(12, 84, 5, 4, 1, 0x39414a); c.box(79, 84, 5, 4, 1, 0x39414a)
            for x in stride(from: 14.0, through: 82, by: 11.3) { c.dot(x, 72, 3.2, 0xf26b2c); c.dot(x, 71.5, 1.6, 0xffc85c) }
            for (x, t) in [(26, -8), (48, 0), (70, 8)] as [(CGFloat, Double)] {
                let b = c.about(x, 70, turn: t); b.line("M\(x) 2V86", 0x9aa5ad, 2.6)
                for (i, y) in [10, 23, 36, 49, 61].enumerated() as EnumeratedSequence<[CGFloat]> {
                    let f = i % 2 == 1, h: CGFloat = f ? 9 : 12
                    b.solid("M\(x - 8) \(y + 2)Q\(x - 7) \(y - 1) \(x) \(y)Q\(x + 8) \(y - 1) \(x + 8) \(y + 3)L\(x + 7) \(y + h)Q\(x) \(y + h + 2) \(x - 7) \(y + h)Z", f ? fat : meat, f ? 0xd9b172 : meatShade, dx: 3, dy: 2)
                    if !f { b.dot(x - 3, y + 5, 1.2, 0xf2c14e); b.dot(x + 2, y + 8, 1.2, 0xd8372a); b.dot(x + 1, y + 3.5, 1, 0xf2c14e) }
                }
            }

        case .butterTea:
            let wood: UInt32 = 0x9b5a34, woodShade: UInt32 = 0x6f3c20, tea: UInt32 = 0xe9b98c
            // The tall churn, bound in brass, and a bowl of tea.
            c.line("M30 2V18", 0xc58a55, 4); c.box(22, 0, 16, 4, 2, 0xc58a55)
            solid("M16 14H44L46 86H14Z", wood, woodShade, dx: 7, dy: 0); c.line("M23 16L22 84M31 16V84", woodShade, 1.4)
            for y in [15, 34, 58, 81] as [CGFloat] { c.line("M\(15.8 - (y - 14) * 0.028) \(y)H\(44.2 + (y - 14) * 0.028)", Self.goldShade, 5); c.line("M\(15.8 - (y - 14) * 0.028) \(y - 1)H\(44.2 + (y - 14) * 0.028)", Self.gold, 2.6) }
            solid("M48 60H92Q90 78 78 82H62Q50 78 48 60Z", china, chinaShade, dx: 6, dy: 0); c.box(60, 81, 20, 6, 2, chinaShade)
            c.line("M52 70Q70 78 88 70", Self.red, 2.6); c.oval(70, 60, 22, 7, chinaShade); c.oval(70, 59, 22, 7, china); c.oval(70, 59.5, 18.5, 5, tea); c.oval(65, 58.5, 6, 1.8, 0xffe39a); c.oval(76, 61, 4, 1.3, 0xffe39a)
            c.line("M62 46Q58 41 62 36Q66 31 62 26M78 46Q74 41 78 36Q82 31 78 26", steam, 3)

        case .longjingTea:
            let glass: UInt32 = 0xd9eef0, tea: UInt32 = 0xd6e27a, teaShade: UInt32 = 0xb0c14e
            solid("M4 88Q20 70 40 78Q64 66 92 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 3)
            c.line("M12 84Q24 76 38 82M54 80Q68 74 82 86", Self.leafShade, 2)
            solid("M24 20H72L67 80Q66 84 60 84H36Q30 84 29 80Z", glass, 0xb3d3d7, dx: 5, dy: 0)
            solid("M27 34H69L65.5 77Q65 81 60 81H36Q31 81 30.5 77Z", tea, teaShade, dx: 6, dy: 0); c.oval(48, 34, 21, 4, 0xe7ef9f); c.oval(48, 20, 24, 4.5, 0xf1fafb); c.oval(48, 20.5, 21, 3, 0xc9e2e5)
            // Flat leaves stand up in the glass.
            for (x, y, t) in [(37, 66, -10), (45, 70, 6), (53, 67, -6), (60, 69, 12), (42, 54, 14), (56, 51, -12), (49, 57, 2)] as [(CGFloat, CGFloat, Double)] { let b = c.about(x, y, turn: t); b.shape("M\(x) \(y + 9)Q\(x - 5) \(y) \(x) \(y - 9)Q\(x + 5) \(y) \(x) \(y + 9)Z", 0x6f9e2f); b.line("M\(x) \(y + 8)V\(y - 6)", 0x93c04a, 1.3) }
            c.line("M33 26L36 74", 0xffffff, 2.4)
            solid("M70 14Q74 2 88 2Q88 14 70 14Z", Self.leaf, Self.leafShade, dx: 2); solid("M68 15Q58 12 58 2Q69 3 68 15Z", 0x86cc54, Self.leafShade, dx: 2)

        case .hairyCrab:
            let shell: UInt32 = 0xe8672f, shellShade: UInt32 = 0xb64517, fur: UInt32 = 0x7b4a2a
            for s in [-1, 1] as [CGFloat] {
                var b = c; b.translateBy(x: 48, y: 0); b.scaleBy(x: s, y: 1)
                b.line("M24 58L40 50L46 62M26 65L41 62L45 76M24 71L36 73L38 85M18 74L26 80L25 88", shellShade, 5); b.line("M24 57.500L39.5 49.500L45.5 61M26 64.500L40.5 61.500L44.5 75", shell, 3)
                b.line("M22 48Q38 44 36 30", shellShade, 7.5); b.line("M22 47.500Q37 43.5 35 30", shell, 5)
                b.oval(35, 25, 9, 7.5, fur)
                b.solid("M28 24Q24 10 32 4Q33 12 37 14Q38 8 43 6Q48 16 42 24Q35 30 28 24Z", shell, shellShade, dx: 3)
                b.line("M10 41V34", shellShade, 3); b.dot(10, 33, 3, 0x33241a)
            }
            solid("M14 58Q14 40 34 39H62Q82 40 82 58Q80 78 58 80H38Q16 78 14 58Z", shell, shellShade, dx: 7, dy: 4)
            c.line("M34 52Q40 58 46 53M50 53Q56 58 62 52M38 66Q48 71 58 66", shellShade, 2.4); c.oval(32, 47, 7, 3, 0xf59a63)

        case .coconut:
            let husk: UInt32 = 0x9a6334, huskShade: UInt32 = 0x6e4320, green: UInt32 = 0x86bf4a, greenShade: UInt32 = 0x5a9330
            c.oval(48, 86, 44, 4, 0xf0cd86)
            solid("M34 46Q34 20 60 18Q86 20 86 48Q84 74 60 76Q36 74 34 46Z", green, greenShade, dx: 7, dy: 3)
            c.oval(60, 25, 14, 6, 0xf5efd8); c.oval(60, 25, 7, 3, 0xdceef0); c.line("M61 25L72 2L80 0", Self.red, 3.4); c.line("M44 36Q40 48 45 60", 0xb4dc7a, 3)
            solid("M4 64Q6 44 28 44Q50 46 52 66Q50 86 28 87Q6 86 4 64Z", husk, huskShade, dx: 6, dy: 3)
            c.about(28, 65, turn: -8).oval(28, 65, 18.5, 16.5, 0xfdfbf4); c.about(28, 66, turn: -8).oval(28, 66, 13, 11, 0xdfe9e6); c.oval(26, 69, 9, 5.5, 0xf2f8f6)
            c.line("M10 52L6 58M46 78L42 82", 0xbf8a55, 2)

        case .eggTart:
            let crust: UInt32 = 0xe9b361, crustShade: UInt32 = 0xba7d31, custard: UInt32 = 0xffd23f, char: UInt32 = 0x8a4a1c
            for (x, y, k) in [(30, 44, 0.78), (68, 46, 0.78), (48, 68, 1.08)] as [(CGFloat, CGFloat, CGFloat)] {
                var b = c; b.translateBy(x: x, y: y); b.scaleBy(x: k, y: k)
                b.solid("M-32 -6L-24 15Q0 22 24 15L32 -6Z", crust, crustShade, dx: 7, dy: 0)
                b.line("M-23 3L-18 15M-13 6L-10 17M-2 7V18M9 6L7 17M20 3L15 15", crustShade, 1.8)
                b.oval(0, -6, 32, 11, crustShade); b.oval(0, -7, 32, 11, crust); b.line("M-29 -9Q0 -20 29 -9", 0xf8d391, 2); b.oval(0, -6.5, 26, 8, custard)
                for (u, v, w) in [(-12, -7, 6), (6, -9, 5), (13, -4, 5), (-3, -3, 4)] as [(CGFloat, CGFloat, CGFloat)] { b.oval(u, v, w, w * 0.4, char) }
                b.line("M-20 -9Q-14 -12 -8 -12.5", 0xfff0a8, 1.8)
            }

        case .pineappleBun:
            let bun: UInt32 = 0xd98b3a, bunShade: UInt32 = 0xa9601d, crust: UInt32 = 0xffcf52, crustShade: UInt32 = 0xdd9f2b
            c.oval(48, 84, 45, 5, chinaShade); c.oval(48, 82, 45, 5, china)
            solid("M8 66Q6 80 24 82H72Q90 80 88 66Q48 54 8 66Z", bun, bunShade, dx: 8, dy: 3)
            solid("M7 64Q6 26 48 24Q90 26 89 64Q84 70 76 66Q66 72 56 67Q46 72 36 67Q26 72 18 66Q10 70 7 64Z", crust, crustShade, dx: 9, dy: 3)
            let dome = SVGPath.cached("M7 64Q6 26 48 24Q90 26 89 64Q84 70 76 66Q66 72 56 67Q46 72 36 67Q26 72 18 66Q10 70 7 64Z"); var top = c; top.clip(to: dome)
            top.line("M2 50L40 16M8 68L62 18M26 74L80 24M48 74L90 36M94 50L56 16M88 68L34 18M70 74L16 24M48 74L6 36", 0xc98722, 2)
            c.line("M20 44Q26 34 36 31", 0xffecab, 3.4)

        case .hamiMelon:
            let rind: UInt32 = 0xd9cf6a, rindShade: UInt32 = 0xa9a03f, flesh: UInt32 = 0xffa95c, fleshShade: UInt32 = 0xea8236
            solid("M10 50Q12 18 46 16Q84 18 88 48Q84 76 50 78Q14 78 10 50Z", rind, rindShade, dx: 8, dy: 4)
            c.line("M20 34Q34 44 30 70M36 20Q50 40 44 77M54 17Q68 40 62 76M70 24Q80 42 76 66M14 44Q44 36 86 44M13 58Q46 52 85 60M26 26Q50 24 76 30", 0xf3edb4, 1.7)
            c.line("M46 17Q46 8 54 4", 0x7e9a3a, 4)
            solid("M12 66Q30 80 60 78Q82 76 94 60Q92 88 54 88Q20 88 12 66Z", flesh, fleshShade, dx: 3, dy: 3); c.line("M12.5 67Q22 87.5 54 87.500Q91 87 93.5 62", 0xb8c05a, 3)
            c.oval(48, 79.5, 17, 2.6, 0xffd59a); for x in [38, 44, 50, 56] as [CGFloat] { c.oval(x, 79.5, 1.8, 1, 0xfff6df) }

        case .tanghulu:
            let fruit: UInt32 = 0xe23b30, fruitShade: UInt32 = 0xa9211b
            for (x, t) in [(34, -13), (62, 13)] as [(CGFloat, Double)] {
                let b = c.about(x, 88, turn: t); b.line("M\(x) 4V88", 0xd8b074, 3)
                for i in 0..<5 {
                    let y = 13 + CGFloat(i) * 13.2; Flat.ball(b, x, y, 8.4, fruit, fruitShade); b.oval(x - 3, y - 3.5, 2.6, 1.7, 0xffc1b5); b.line("M\(x - 1.5) \(y + 6)L\(x) \(y + 4)L\(x + 1.5) \(y + 6)", 0x7a1712, 1.2)
                }
                // The sugar runs out into a crisp edge at the top.
                b.shape("M\(x - 3) 5Q\(x) -3 \(x + 4) 4Z", 0xffe2b0)
            }

        case .zongzi:
            let wrap: UInt32 = 0x6f9f45, wrapShade: UInt32 = 0x4a7830, rice: UInt32 = 0xfff8e6
            solid("M34 72L62 24Q66 18 70 24L94 68Q96 76 88 76H40Z", wrap, wrapShade, dx: 7, dy: 2)
            c.line("M66 22L58 75M66 22L78 75", wrapShade, 1.8); c.line("M50 46Q66 54 82 46M44 58Q66 68 89 58", 0xf3e2b3, 2.6); c.line("M66 50L60 42M66 50L73 42", 0xf3e2b3, 2.4)
            // One opened: sticky rice round its filling.
            solid("M0 82L12 62Q30 74 60 66L58 84Q30 92 0 82Z", wrap, wrapShade, dx: 4, dy: 2)
            solid("M8 76L26 42Q30 36 34 42L54 74Q32 84 8 76Z", rice, 0xdfd2b2, dx: 6, dy: 2)
            solid("M22 66L29 54Q32 51 35 54L42 66Q32 71 22 66Z", 0xa9523a, 0x7b3623, dx: 3); c.line("M27 61Q32 63 37 61", 0xf0b9a0, 2)
            for (x, y) in [(18, 68), (30, 46), (44, 70), (24, 74), (38, 54)] as [(CGFloat, CGFloat)] { c.oval(x, y, 2, 1.2, 0xe9dcbc) }

        case .buddhaJumps:
            let jar: UInt32 = 0x8c4a2b, jarShade: UInt32 = 0x61301a, shine: UInt32 = 0xbd7449
            c.box(20, 82, 56, 6, 2, 0x55606a)
            solid("M32 26H64Q66 32 74 38Q88 48 84 64Q80 80 68 84H28Q16 80 12 64Q8 48 22 38Q30 32 32 26Z", jar, jarShade, dx: 10, dy: 3)
            c.line("M22 46Q18 56 22 68", shine, 3.6)
            c.about(48, 58, turn: 45).box(35, 45, 26, 26, 2, Self.red); for t in [0.0, 90, 180, 270] { c.about(48, 58, turn: t).oval(48, 52, 3.4, 4.6, Self.gold) }; c.dot(48, 58, 2.4, Self.redShade)
            solid("M30 14Q48 6 66 14L68 26Q48 32 28 26Z", 0xe9d3a0, 0xc3a768, dx: 5); c.line("M29 24Q48 30 67 24", Self.red, 3); c.line("M38 15L36 25M48 12V27M58 15L60 25", 0xc3a768, 1.5)
            c.line("M16 28Q12 23 16 18Q20 13 16 8M80 28Q76 23 80 18Q84 13 80 8", steam, 3)

        default: break
        }
    }
}
