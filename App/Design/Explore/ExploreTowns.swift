import SwiftUI

/// Explore's old towns, temples, gardens and parks: the sixth set.
extension ExploreArt {
    func drawTowns(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let white: UInt32 = 0xf6f3ec, whiteShade: UInt32 = 0xd2ccbd, roof: UInt32 = 0x5b6872, roofShade: UInt32 = 0x3f4a54, wood: UInt32 = 0x9a6238, woodShade: UInt32 = 0x714425
        let water: UInt32 = 0x5fb6d6, waterShade: UInt32 = 0x3b93b8, foam: UInt32 = 0xc6ebfa, stone: UInt32 = 0xc9ced1, stoneShade: UInt32 = 0x979fa6, dark: UInt32 = 0x4a3428
        let amber: UInt32 = 0xf2b53a, amberShade: UInt32 = 0xc98a1e, ochre: UInt32 = 0xeabf5c, ochreShade: UInt32 = 0xc4923a, maroon: UInt32 = 0x8e3b32, maroonShade: UInt32 = 0x6b2a24
        /// A roof with lifted corners: `w` is half its width, `y` its lower edge.
        func eaves(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) {
            solid("M\(x - w * 0.55) \(y - h)H\(x + w * 0.55)Q\(x + w * 0.7) \(y - 3) \(x + w) \(y - 3)Q\(x) \(y + 4) \(x - w) \(y - 3)Q\(x - w * 0.7) \(y - 3) \(x - w * 0.55) \(y - h)Z", lit, shade)
        }
        func wall(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ lit: UInt32, _ shade: UInt32) { solid("M\(x) \(y)H\(x + w)V\(y + h)H\(x)Z", lit, shade, dx: min(5, w * 0.2), dy: 0) }
        func pond(_ y: CGFloat) { solid("M2 \(y + 2)Q48 \(y - 3) 94 \(y + 2)V84Q48 92 2 84Z", water, waterShade, dx: 0, dy: 3); c.line("M10 \(y + 6)H24M44 \(y + 7)H60M74 \(y + 5)H86", foam, 1.5) }
        func lantern(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 3) { c.line("M\(x) \(y - r - 2)V\(y + r + 3)", Self.goldShade, 1); c.oval(x, y, r, r * 0.9, Self.red); c.oval(x - r * 0.3, y, r * 0.35, r * 0.7, 0xf08a6a) }
        func tree(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32 = Self.leaf, _ shade: UInt32 = Self.leafShade) { c.line("M\(x) \(y)V\(y + r * 2)", Self.bark, r * 0.35); ball(x, y, r, lit, shade) }
        func posts(_ xs: [CGFloat], _ y: CGFloat, _ h: CGFloat, _ color: UInt32, _ w: CGFloat = 2.6) { for x in xs { c.line("M\(x) \(y)V\(y + h)", color, w) } }

        switch self {
        case .wuzhen:
            pond(74)
            // Houses on stilts, and the long blue cloths of its dye works.
            posts([8, 20, 32, 44], 66, 14, woodShade, 2.2); wall(4, 46, 44, 22, wood, woodShade); eaves(26, 48, 27, 12, roof, roofShade)
            for x in [9, 20, 31] as [CGFloat] { c.box(x, 52, 8, 10, 1, dark); c.line("M\(x + 4) 52V62M\(x) 57H\(x + 8)", ochre, 1) }
            c.line("M54 78V10M90 78V10M52 12H92", Self.bark, 2.4)
            for (x, y, d) in [(57, 62, 0), (69, 68, 1), (81, 58, 0)] as [(CGFloat, CGFloat, Int)] {
                solid("M\(x) 12H\(x + 9)V\(y)Q\(x + 5) \(y + 3) \(x) \(y)Z", d == 0 ? 0x3d6fb5 : 0x5b8fd0, d == 0 ? 0x28508a : 0x3d6fb5, dx: 2, dy: 0)
                for k in 0..<4 { c.dot(x + 4.3, 20 + CGFloat(k) * 11, 2, white) }
            }
            solid("M22 78Q36 82 52 78L48 85H27Z", woodShade, dark, dx: 3); solid("M29 79Q37 68 45 79Z", ochre, ochreShade, dx: 3)

        case .xitang:
            pond(74)
            wall(2, 40, 92, 8, white, whiteShade); solid("M8 24H88L96 42H0Z", roof, roofShade, dx: 4, dy: 3); c.line("M18 27L13 39M32 27L29 39M48 27V39M64 27L67 39M78 27L83 39", roofShade, 1.4)
            c.box(4, 46, 88, 28, 0, 0x7a5338); c.box(4, 46, 88, 24, 0, 0x5c3c29); posts([5, 22, 39, 57, 74, 91], 44, 32, wood, 3.4)
            c.line("M4 66H92", wood, 2); c.box(1, 73, 94, 4, 1, stoneShade); c.box(1, 73, 94, 2.4, 1, stone)
            for x in [13.5, 30.5, 48, 65.5, 82.5] as [CGFloat] { lantern(x, 53, 4) }

        case .tongli:
            pond(68)
            wall(66, 38, 28, 32, white, whiteShade); eaves(80, 40, 18, 11, roof, roofShade); c.box(76, 54, 8, 14, 1, dark)
            solid("M2 70Q22 46 40 46Q58 46 80 70L74 74Q64 58 41 58Q18 58 9 74Z", stone, stoneShade, dx: 2, dy: 4)
            c.line("M14 60Q28 41 40 41Q54 41 68 60", stone, 2); posts([22, 31, 40, 49, 58], 44, 6, stone, 1.8)
            c.line("M22 77Q41 90 60 77", stoneShade, 1.8)
            c.line("M14 70Q10 40 22 20", Self.bark, 4)
            for (x, y) in [(6, 48), (13, 54), (21, 50), (30, 44), (36, 36)] as [(CGFloat, CGFloat)] { c.line("M20 18Q\(x) 18 \(x) \(y)", Self.leaf, 4) }
            ball(20, 17, 9, Self.leaf, Self.leafShade)

        case .disneyland:
            // A storybook castle, nobody's in particular.
            let spire: UInt32 = 0x5b7fd6, spireShade: UInt32 = 0x3c5aa8, pale: UInt32 = 0xfbe9ee, paleShade: UInt32 = 0xe0bccb
            func tower(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) {
                wall(x - w / 2, y, w, 82 - y, pale, paleShade); solid("M\(x) \(y - h)L\(x + w * 0.75) \(y + 1)H\(x - w * 0.75)Z", spire, spireShade, dx: w * 0.3, dy: 0)
                c.line("M\(x) \(y - h)V\(y - h - 6)", Self.goldShade, 1.4); c.shape("M\(x) \(y - h - 7)L\(x + 6) \(y - h - 5)L\(x) \(y - h - 3)Z", Self.gold); c.box(x - 1.6, y + 5, 3.2, 6, 1.6, spireShade)
            }
            tower(48, 32, 15, 22); tower(31, 44, 11, 18); tower(65, 44, 11, 18); wall(24, 58, 48, 26, pale, paleShade); tower(17, 58, 13, 18); tower(79, 58, 13, 18)
            for x in [26, 34, 42, 50, 58, 66] as [CGFloat] { c.box(x, 54, 5, 6, 0.5, pale) }
            solid("M39 84V72Q39 63 48 63Q57 63 57 72V84Z", woodShade, dark, dx: 3); c.dot(48, 46, 3.4, Self.gold)
            c.oval(48, 85, 44, 3.6, Self.leafShade); ball(9, 82, 5, Self.leaf, Self.leafShade); ball(87, 82, 5, Self.leaf, Self.leafShade)
            for (x, y, k) in [(14, 16, Self.gold), (82, 14, 0xef7ba5), (88, 34, Self.gold)] as [(CGFloat, CGFloat, UInt32)] { c.line("M\(x - 5) \(y)H\(x + 5)M\(x) \(y - 5)V\(y + 5)M\(x - 3) \(y - 3)L\(x + 3) \(y + 3)M\(x + 3) \(y - 3)L\(x - 3) \(y + 3)", k, 1.5) }

        case .universal:
            let rail: UInt32 = 0xe2574c, railShade: UInt32 = 0xb23a33
            c.oval(48, 85, 44, 3.6, Self.leafShade)
            for x in [12, 24, 74, 86] as [CGFloat] { c.line("M\(x) \(x < 40 ? 84 - (x - 4) * 1.5 : 84 - (90 - x) * 1.3)V85", stoneShade, 2.2) }
            c.line("M4 82Q18 66 26 40Q34 12 48 12Q66 12 66 32Q66 52 48 52Q32 52 32 34Q33 20 46 20", railShade, 6.5); c.line("M4 82Q18 66 26 40Q34 12 48 12Q66 12 66 32Q66 52 48 52Q36 52 36 66Q40 82 62 72Q76 64 92 80", rail, 3.6)
            // The train at the top of the loop.
            for (x, y, t) in [(36, 13, -42), (47, 8, -4), (58, 10, 26)] as [(CGFloat, CGFloat, Double)] { let k = c.about(x, y, turn: t); k.box(x - 5.5, y - 4, 11, 8, 2.5, 0x2f6fb8); k.box(x - 5.5, y - 4, 11, 4, 2, 0x57a0e0); k.dot(x, y - 6, 2.6, 0xf6cfa8) }
            ball(76, 44, 13, 0x4fa3e0, 0x2f78b5); c.shape("M68 38Q74 32 80 36Q78 42 73 42Q72 48 68 46Z", Self.leaf); c.shape("M78 46Q84 42 88 47Q85 54 80 54Z", Self.leaf); c.line("M76 57V66M69 67H83", Self.goldShade, 3)

        case .chimelong:
            pond(74)
            let fish: UInt32 = 0x4b83b8, fishShade: UInt32 = 0x2f5d8a
            solid("M84 40Q94 24 95 14Q82 18 76 34Z", fish, fishShade); solid("M84 42Q94 46 95 60Q82 56 77 46Z", fishShade, 0x234a70)
            solid("M3 46Q2 26 30 22Q62 18 86 40Q66 66 34 66Q6 66 3 46Z", fish, fishShade, dx: 3, dy: 5); solid("M40 22Q50 6 60 8Q56 18 60 28Z", fish, fishShade)
            c.shape("M4 50Q22 58 48 58Q66 56 78 46Q62 66 34 66Q8 66 4 50Z", 0xe8f2f8)
            for (x, y) in [(24, 30), (34, 28), (45, 28), (56, 32), (66, 37), (29, 38), (40, 37), (51, 39), (61, 43), (74, 40)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2, 0xdcedf8) }
            c.line("M6 50Q14 54 24 52", fishShade, 2); c.dot(15, 42, 2.8, dark); c.dot(15.8, 41, 0.9, white); solid("M36 56Q34 72 48 74Q50 64 48 56Z", fish, fishShade)

        case .shangriLa:
            // The monastery on its hill, and a great prayer wheel.
            solid("M0 88Q30 62 96 74V88Z", Self.leaf, Self.leafShade, dx: 0, dy: 3)
            wall(4, 46, 52, 32, white, whiteShade); wall(12, 32, 36, 16, maroon, maroonShade); c.box(4, 46, 52, 4, 0, maroon)
            for x in [9, 19, 29, 39, 48] as [CGFloat] { c.shape("M\(x) 56H\(x + 5)L\(x + 6) 65H\(x - 1)Z", dark) }
            eaves(30, 34, 24, 10, amber, amberShade); eaves(30, 24, 14, 9, amber, amberShade); c.line("M30 15V8", Self.goldShade, 2.4); c.dot(30, 8, 2.4, Self.gold)
            c.box(58, 80, 34, 6, 2, stoneShade); c.line("M75 26V82", woodShade, 3)
            solid("M62 38H88V74Q75 80 62 74Z", Self.gold, Self.goldShade, dx: 7, dy: 0); solid("M58 38Q75 22 92 38Q75 43 58 38Z", amber, amberShade); c.dot(75, 27, 3, Self.gold)
            c.line("M62 46Q75 50 88 46M62 67Q75 72 88 67", Self.red, 2.4); c.line("M66 54V63M71 55.5V64.5M77 55.5V64.5M83 54V63", 0xa86a12, 2)

        case .jokhang:
            c.oval(48, 86, 45, 3, stoneShade); wall(4, 50, 88, 35, white, whiteShade); c.box(4, 50, 88, 7, 0, maroon); c.box(4, 50, 88, 2, 0, amber)
            wall(28, 40, 40, 45, white, whiteShade); c.box(28, 40, 40, 8, 0, maroon); posts([34, 43, 53, 62], 62, 22, Self.red, 3.6); c.box(30, 58, 36, 4, 1, 0x3b7fb5); c.box(36, 66, 24, 19, 0, dark); posts([36, 44, 52, 60], 64, 21, Self.red, 3)
            for x in [9, 18, 74, 83] as [CGFloat] { c.shape("M\(x) 63H\(x + 6)L\(x + 7) 74H\(x - 1)Z", dark); c.box(x - 1, 61, 8, 2.4, 0, 0x3b7fb5) }
            eaves(17, 50, 13, 9, amber, amberShade); eaves(79, 50, 13, 9, amber, amberShade)
            // The wheel of the law between two deer.
            c.dot(48, 26, 10, Self.goldShade); c.dot(48, 26, 9, Self.gold); c.dot(48, 26, 6, maroon); c.line("M48 18V34M40 26H56M42.5 20.5L53.5 31.5M53.5 20.5L42.5 31.5", Self.gold, 1.7); c.box(44, 35, 8, 5, 1, Self.goldShade)
            for s in [1, -1] as [CGFloat] { let k = c.about(48, 0, sx: s); k.shape("M23 40V32Q23 27 29 27L32 20L36 21L35 25L33 29Q35 33 35 40Z", Self.goldShade); k.shape("M23 40V32Q23 27 28 27L31 20L35 21L33 25L32 29Q33 33 33 40Z", Self.gold) }

        case .labrang:
            c.oval(48, 86, 44, 3.4, stoneShade)
            for (x, y, w, h) in [(8, 68, 80, 18), (17, 54, 62, 14), (26, 42, 44, 12)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] {
                wall(x, y, w, h, white, whiteShade); c.box(x - 1, y - 2, w + 2, 5, 1, maroon); c.box(x - 1, y - 2, w + 2, 1.8, 0.5, amber)
                var k = x + 5; while k < x + w - 6 { c.box(k, y + 6, 5, h - 9, 0.5, dark); k += 10 }
            }
            solid("M34 40Q31 24 48 22Q65 24 62 40Z", Self.gold, Self.goldShade); c.box(42, 28, 12, 12, 5, maroon); c.line("M36 37H60", amberShade, 1.8)
            solid("M44 22L47 6H49L52 22Z", Self.gold, Self.goldShade, dx: 3, dy: 0); c.line("M43.5 18H52.5M44.5 13.5H51.5", amberShade, 1.4); c.dot(48, 5, 2.6, Self.gold)

        case .wuhou:
            // Zhuge Liang in his silk cap, with his feather fan.
            solid("M10 88Q8 54 34 48H60Q86 54 84 88Z", 0xe9e6da, 0xc2bda9); solid("M36 48L48 88L60 48Z", 0x4c8b84, 0x346660, dx: 4, dy: 0); c.line("M36 48L47 86M60 48L49 86", dark, 2.4)
            solid("M32 26Q32 12 48 12Q64 12 64 26V32Q64 48 48 48Q32 48 32 32Z", 0xf6d2ab, 0xdcab7e); solid("M30 24V8Q48 0 66 8V24Q48 18 30 24Z", 0x4c8b84, 0x346660); c.line("M40 6V20M48 4.5V19M56 6V20", 0xd9efe9, 1.8)
            c.line("M37 29Q41 27 44 29M52 29Q55 27 59 29", dark, 1.8); c.dot(41, 33, 1.8, dark); c.dot(55, 33, 1.8, dark); c.shape("M40 40Q48 36 56 40Q54 60 48 64Q42 60 40 40Z", dark); c.line("M45 41Q48 43 51 41", Self.red, 1.6)
            c.line("M66 82L70 66", woodShade, 3)
            for t in [-50, -25, 0, 25, 50] as [Double] { let k = c.about(70, 68, turn: t); k.oval(70, 52, 6, 15, 0xc9c4b4); k.oval(69, 52, 5, 14, 0xffffff); k.line("M70 66V42", 0xb8b2a0, 1) }
            c.dot(70, 68, 4, Self.red); ball(66, 78, 5, 0xf6d2ab, 0xdcab7e)

        case .lingyin:
            // A laughing Buddha cut into the cliff.
            solid("M2 88Q0 40 18 22Q38 4 64 12Q92 22 94 88Z", 0xa3a79c, 0x7b8076); c.line("M10 60Q14 36 26 26M84 70Q86 44 74 28M20 80L16 70", 0x7b8076, 2.4)
            solid("M22 86V50Q22 26 48 26Q74 26 74 50V86Z", 0x6c7168, 0x575b53, dx: 3); let s: UInt32 = 0xd6d2c2, t: UInt32 = 0xaaa591
            solid("M24 86Q22 62 40 56H58Q76 62 74 86Z", s, t); c.oval(48, 74, 15, 11, 0xe4e1d3); c.line("M34 70Q48 88 62 70", t, 1.8); c.dot(48, 77, 1.3, t); ball(48, 45, 12.5, s, t); c.oval(35.5, 47, 2.6, 5, s); c.oval(60.5, 47, 2.6, 5, t)
            c.line("M41 42Q43.5 40 46 42M50 42Q52.5 40 55 42", 0x6c7168, 1.6); c.line("M41 48Q48 56 55 48", 0x6c7168, 2)
            for (x, y, r) in [(12, 26, 9), (24, 14, 8), (80, 20, 9), (90, 34, 6), (6, 82, 6), (90, 82, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }

        case .fuzimiao:
            c.box(4, 6, 88, 80, 14, 0x24365e); pond(66); c.shape("M4 74H92V74Q92 86 80 86H16Q4 86 4 74Z", 0x2c5f8f); c.line("M14 78H30M50 80H70M22 83H40", 0xffd27a, 1.6)
            wall(20, 40, 56, 26, Self.red, Self.redShade); eaves(48, 42, 38, 11, roof, roofShade); wall(32, 22, 32, 10, Self.red, Self.redShade); eaves(48, 25, 25, 11, roof, roofShade)
            c.line("M12 39Q48 46 84 39M25 22Q48 28 71 22", Self.gold, 1.6); for x in [25, 35, 53, 63] as [CGFloat] { c.box(x, 47, 7, 17, 1, 0xffdf8c) }; c.box(44, 47, 7, 19, 1, dark)
            for x in [14, 82] as [CGFloat] { lantern(x, 50, 4) }
            solid("M26 74H72L66 82H33Z", wood, woodShade); c.box(36, 66, 26, 8, 1, 0xffdf8c); solid("M32 66Q49 56 67 66Z", amber, amberShade); lantern(30, 70, 2.6); lantern(69, 70, 2.6)
            c.dot(76, 16, 4.5, 0xfff1c4)

        case .mingXiaoling:
            for (x, y, r, a) in [(14, 34, 14, 0), (34, 22, 15, 1), (60, 20, 16, 0), (82, 32, 14, 1)] as [(CGFloat, CGFloat, CGFloat, Int)] { tree(x, y, r, a == 0 ? 0xf0a035 : 0xe06a3a, a == 0 ? 0xc87a1e : 0xb34a25) }
            solid("M2 84Q48 72 94 84Q48 94 2 84Z", 0xcdb88c, 0xa8946a, dx: 0, dy: 3)
            // One of the stone elephants along the way to the tomb.
            solid("M28 82V52Q28 40 44 40H60Q66 32 76 36Q88 40 87 56Q87 70 82 78Q78 80 78 74Q80 62 76 60L72 82H60V68H42V82Z", stone, stoneShade, dx: 4); solid("M62 42Q72 40 73 52Q72 62 64 60Q58 54 62 42Z", stone, stoneShade, dx: 3); c.dot(79, 47, 1.8, dark)
            c.line("M28 54Q23 60 25 70", stoneShade, 2.4); c.box(24, 82, 56, 4, 1, stoneShade)

        case .slenderLake:
            pond(72)
            solid("M14 74V60H82V74H74Q74 66 68 66Q62 66 62 74H57Q57 63 48 63Q39 63 39 74H34Q34 66 28 66Q22 66 22 74Z", stone, stoneShade, dx: 3); c.box(12, 58, 72, 4, 1, 0xe4e7e8)
            func pavilion(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ base: CGFloat) { posts([x - w * 0.6, x, x + w * 0.6], y, base - y, Self.red, 2.4); eaves(x, y + 1, w, w * 0.75, amber, amberShade); c.line("M\(x) \(y - w * 0.75)V\(y - w * 0.75 - 5)", Self.goldShade, 2) }
            pavilion(19, 42, 13, 58); pavilion(77, 42, 13, 58); pavilion(34, 38, 12, 58); pavilion(62, 38, 12, 58); posts([38, 45, 51, 58], 36, 22, Self.red, 2.8); eaves(48, 36, 20, 10, amber, amberShade); eaves(48, 26, 13, 11, amber, amberShade); c.line("M48 15V8", Self.goldShade, 2.4); c.dot(48, 8, 2.2, Self.gold)

        case .tigerHill:
            solid("M0 88Q14 66 48 68Q82 66 96 88Z", Self.leaf, Self.leafShade, dx: 3, dy: 3)
            // It leans, and has done for centuries.
            let k = c.about(48, 76, turn: 4)
            for i in 0..<7 { let f = CGFloat(i), w = 17 - f * 1.5, y = 68 - f * 8.6
                k.solid("M\(48 - w) \(y)H\(48 + w)V\(y + 8)H\(48 - w)Z", 0xc79a6c, 0x9d7148, dx: 5, dy: 0); k.box(48 - w - 2, y - 1.6, w * 2 + 4, 3, 1, 0x7c5636); k.box(45.5, y + 2.6, 5, 5.4, 2.4, dark); k.box(48 - w * 0.7, y + 3, 3, 4, 1, 0x7c5636); k.box(48 + w * 0.7 - 3, y + 3, 3, 4, 1, 0x7c5636) }
            k.solid("M38 15.5L48 5L58 15.5Z", 0x7c5636, 0x5a3d25, dx: 4, dy: 0)
            for (x, y, r) in [(12, 74, 9), (25, 78, 7), (74, 77, 8), (87, 75, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }

        case .lionGrove:
            pond(74); let rock: UInt32 = 0xbfc3bd, rockShade: UInt32 = 0x8d938c
            solid("M4 78Q2 56 12 48Q8 34 20 28Q22 16 34 18Q46 14 48 28Q58 34 54 48Q64 56 62 78Z", rock, rockShade, dx: 4, dy: 3)
            for (x, y, a, b) in [(20, 40, 4, 5), (34, 33, 4.5, 4), (43, 45, 4, 6), (15, 60, 4, 5), (30, 56, 6, 7), (50, 64, 4, 5)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { c.oval(x, y, a, b, 0x5f665f) }
            // The rock on top looks like a lion.
            c.dot(30, 20, 2, 0x5f665f); c.dot(38, 20, 2, 0x5f665f); c.line("M31 25Q34 28 37 25", 0x5f665f, 1.8); ball(24, 15, 3.6, rock, rockShade); ball(43, 15, 3.6, rock, rockShade)
            posts([64, 77, 90], 50, 26, Self.red, 2.8); c.box(61, 72, 33, 5, 1, stone); eaves(77, 51, 19, 15, roof, roofShade); c.line("M77 36V30", roofShade, 2.6); c.line("M64 66H90", Self.redShade, 1.8); c.oval(70, 84, 6, 2, Self.leaf); c.dot(71, 82, 2, 0xf59ac0)

        case .yuGarden:
            pond(70)
            wall(20, 46, 56, 24, Self.red, Self.redShade); for x in [25, 35, 45, 55, 65] as [CGFloat] { c.box(x, 51, 6, 14, 1, 0xf4dca8); c.line("M\(x + 3) 51V65M\(x) 58H\(x + 6)", woodShade, 1) }
            // Corners that curl right up.
            func curl(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { solid("M\(x - w * 0.4) \(y - h)H\(x + w * 0.4)Q\(x + w * 0.6) \(y - 4) \(x + w) \(y - 11)Q\(x + w * 0.9) \(y + 1) \(x) \(y + 1)Q\(x - w * 0.9) \(y + 1) \(x - w) \(y - 11)Q\(x - w * 0.6) \(y - 4) \(x - w * 0.4) \(y - h)Z", roof, roofShade) }
            curl(48, 48, 40, 13); wall(34, 26, 28, 10, Self.red, Self.redShade); c.box(39, 28, 18, 6, 1, 0xf4dca8); curl(48, 28, 27, 14); c.line("M48 14V7", roofShade, 3); c.dot(48, 7, 2.4, roof)
            // The bridge of nine turns.
            c.line("M4 84L22 78L34 85L50 77L64 85L78 78L92 83", stoneShade, 5); c.line("M4 82.5L22 76.5L34 83.5L50 75.5L64 83.5L78 76.5L92 81.5", 0xe4e7e8, 3)

        case .yonghe:
            c.oval(48, 86, 44, 3, stoneShade); posts([13, 34, 62, 83], 44, 40, Self.red, 6); for x in [13, 34, 62, 83] as [CGFloat] { c.box(x - 5, 78, 10, 8, 1.5, stone) }
            c.box(9, 44, 78, 9, 1, 0x2b8a7a); c.box(9, 44, 78, 2.4, 0, Self.gold); c.box(31, 34, 34, 18, 1, 0x2f66b0); c.box(38, 36, 20, 12, 1, Self.gold); c.box(40, 38, 16, 8, 0.5, 0x23447c); c.line("M44 40V44M48 40V44M52 40V44", Self.gold, 1.6)
            for x in [14, 21, 28, 68, 75, 82] as [CGFloat] { c.dot(x, 49.5, 1.8, Self.gold) }
            eaves(20, 44, 19, 12, amber, amberShade); eaves(76, 44, 19, 12, amber, amberShade); eaves(48, 34, 27, 16, amber, amberShade); c.line("M33 18H63", amberShade, 3); c.dot(33, 17, 2.6, Self.gold); c.dot(63, 17, 2.6, Self.gold)

        case .mingTombs:
            solid("M0 60Q20 34 48 40Q76 32 96 60V88H0Z", Self.pine, Self.pineShade, dx: 0, dy: 3); wall(12, 58, 72, 28, 0xb9b2a6, 0x8d867a); for x in [12, 22, 32, 42, 52, 62, 72] as [CGFloat] { c.box(x, 53, 7, 6, 0.5, 0xb9b2a6) }
            solid("M39 86V74Q39 65 48 65Q57 65 57 74V86Z", dark, 0x2e2018, dx: 3); wall(30, 36, 36, 18, Self.red, Self.redShade); c.box(43, 41, 10, 13, 4.5, dark); c.box(45, 44, 6, 10, 1, stone)
            eaves(48, 38, 28, 10, amber, amberShade); wall(36, 22, 24, 7, Self.red, Self.redShade); eaves(48, 24, 21, 11, amber, amberShade); c.line("M37 12H59", amberShade, 2.6)
            tree(8, 66, 7, Self.pine, Self.pineShade); tree(89, 66, 7, Self.pine, Self.pineShade)

        case .yuanmingyuan:
            let m = Self.marble, ms = Self.marbleShade
            c.oval(48, 85, 45, 4, Self.leaf)
            // What the fire left of the great waterworks.
            for (x, y) in [(14, 40), (30, 22), (62, 22), (78, 34)] as [(CGFloat, CGFloat)] { c.box(x - 6, 78, 13, 6, 1, ms); solid("M\(x - 4) \(y)H\(x + 5)V78H\(x - 4)Z", m, ms, dx: 3, dy: 0); c.line("M\(x - 1) \(y + 6)V74", ms, 1.2); c.box(x - 6, y - 3, 13, 5, 1, m); c.box(x - 6, y, 13, 2, 0.5, ms) }
            solid("M22 18L30 8L46 4L62 9L72 18L68 22H26Z", m, ms, dx: 3, dy: 3); c.oval(46, 14, 6, 3.6, ms); solid("M38 78V46Q38 34 46 34Q54 34 54 46V78H50V48Q50 39 46 39Q42 39 42 48V78Z", m, ms, dx: 2, dy: 0)
            solid("M2 84L6 74L16 76L18 85Z", m, ms); solid("M82 85L84 76L94 78L95 86Z", m, ms); solid("M44 86L48 80L58 81L60 87Z", m, ms); c.line("M9 72L7 66M88 74L92 68", Self.leafShade, 1.8)

        case .tiananmen:
            solid("M4 54H92L95 82H1Z", 0xc8473b, 0x9c3229, dx: 4, dy: 0); c.box(3, 52, 90, 3, 0.5, ochre); c.box(1, 80, 94, 5, 1, Self.marbleShade); c.box(1, 80, 94, 3, 1, Self.marble)
            for (x, w, h) in [(48, 11, 18), (31, 8, 14), (65, 8, 14), (17, 7, 12), (79, 7, 12)] as [(CGFloat, CGFloat, CGFloat)] { c.box(x - w / 2, 80 - h, w, h, w / 2, 0x5b1d18); c.box(x - w / 2, 80 - h / 2, w, h / 2, 0, 0x5b1d18) }
            c.box(9, 47, 78, 5, 1, Self.marble); c.line("M14 47V52M24 47V52M34 47V52M44 47V52M54 47V52M64 47V52M74 47V52M83 47V52", Self.marbleShade, 1.2)
            c.box(14, 35, 68, 12, 0, 0x7c231d); posts([15, 24, 33, 42, 54, 63, 72, 81], 35, 12, Self.red, 3.4); eaves(48, 36, 45, 11, amber, amberShade); wall(24, 21, 48, 6, Self.red, Self.redShade); c.box(24, 21, 48, 2.6, 0, 0x2b8a7a); eaves(48, 22, 34, 12, amber, amberShade); c.line("M30 10H66", amberShade, 3); c.dot(30, 9, 2.2, Self.gold); c.dot(66, 9, 2.2, Self.gold)

        case .beihai:
            pond(76); solid("M4 80Q16 44 48 46Q80 44 92 80Q48 86 4 80Z", Self.leaf, Self.leafShade, dx: 3, dy: 3)
            for (x, y, r) in [(16, 70, 8), (30, 62, 7), (66, 62, 7), (81, 70, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            c.box(32, 48, 32, 6, 1, whiteShade); c.box(34, 44, 28, 6, 1, white)
            solid("M36 45Q30 24 48 24Q66 24 60 45Z", 0xffffff, whiteShade); c.box(43, 31, 10, 11, 5, Self.red); c.box(45, 33, 6, 8, 3, Self.gold)
            solid("M44 25L46 10H50L52 25Z", 0xffffff, whiteShade, dx: 3, dy: 0); c.box(41, 7, 14, 3.4, 1, Self.goldShade); c.dot(48, 4.6, 2.6, Self.gold)
            posts([42, 48, 54], 66, 12, Self.red, 2.4); eaves(48, 67, 12, 8, amber, amberShade)

        case .chenHall:
            c.oval(48, 86, 45, 3, stoneShade); wall(4, 50, 88, 35, 0xa9b0ac, 0x7e8682); c.line("M8 58H30M8 64H30M8 70H30M8 76H30M66 58H88M66 64H88M66 70H88M66 76H88", 0x8f9793, 1)
            for x in [14, 74] as [CGFloat] { c.box(x, 60, 9, 12, 1, 0x3f6f6a); c.line("M\(x + 4.5) 60V72M\(x) 66H\(x + 9)", white, 1) }
            c.box(34, 48, 28, 37, 0, dark); posts([36, 60], 48, 36, stone, 3.6); c.box(41, 58, 14, 27, 1, 0x7a2a22); c.line("M48 58V85", dark, 1.2); c.dot(45, 71, 1.5, Self.gold); c.dot(51, 71, 1.5, Self.gold); c.box(40, 50, 16, 5, 1, Self.gold)
            solid("M2 38H94L92 52H4Z", 0x4f6d62, 0x37504a, dx: 2, dy: 3); posts([12, 24, 36, 48, 60, 72, 84], 41, 8, 0x37504a, 1.4)
            // The ridge crowded with little pottery figures.
            c.box(6, 27, 84, 11, 1, 0x2b8a7a); c.box(6, 36, 84, 2.4, 0, ochre)
            for i in 0..<10 { let x = 11 + CGFloat(i) * 8.2; let k: UInt32 = [0xe2574c, 0xf2b53a, 0x4fa3e0, 0xf6f3ec][i % 4]; c.box(x - 2.4, 29.6, 4.8, 6, 1.6, k); c.dot(x, 28.6, 1.9, 0xf6d2ab) }
            solid("M14 27Q12 14 26 16Q22 20 28 27Z", Self.gold, Self.goldShade, dx: 3); solid("M82 27Q84 14 70 16Q74 20 68 27Z", Self.gold, Self.goldShade, dx: 3); c.dot(48, 21, 5.6, Self.red); c.dot(46.6, 19.6, 1.8, 0xf08a6a)

        case .victoriaPeak:
            for (x, y, w, k) in [(4, 40, 11, 0), (17, 26, 10, 1), (29, 46, 11, 0)] as [(CGFloat, CGFloat, CGFloat, Int)] { wall(x, y, w, 86 - y, k == 0 ? 0x9cc4dc : 0xc3d6e0, k == 0 ? 0x6394b3 : 0x8fa9b8); var j = y + 5; while j < 80 { c.line("M\(x + 2.5) \(j)H\(x + w - 3.5)", 0xeff6f9, 1.6); j += 6 } }
            solid("M10 88L94 28V88Z", Self.leaf, Self.leafShade, dx: 0, dy: 4); c.line("M12 84L94 25", stoneShade, 5); c.line("M12 82L94 23", stone, 2)
            for (x, y, r) in [(80, 70, 9), (62, 80, 7), (90, 56, 7)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.pine, Self.pineShade) }
            // The tram climbs at such a slope that the buildings seem to lean.
            let k = c.about(54, 46, turn: -35.7); k.box(30, 32, 48, 20, 4, 0x8f2f27); k.box(30, 32, 46, 18, 4, 0xc8473b); k.box(30, 32, 46, 4, 2, white); k.box(30, 46, 46, 2, 0, Self.gold)
            for x in [34, 43, 52, 61] as [CGFloat] { k.box(x, 37.5, 7, 7, 1.4, 0xd8f0fa) }; k.box(70, 37.5, 4.5, 12, 1, 0x8f2f27)

        case .whiteHorse:
            wall(2, 40, 92, 44, 0xc8473b, 0x9c3229); solid("M0 32H96L94 42H2Z", roof, roofShade, dx: 2, dy: 3); c.box(66, 54, 18, 30, 9, dark); c.box(66, 66, 18, 18, 0, dark); eaves(75, 34, 19, 10, roof, roofShade); c.box(8, 80, 52, 6, 1, stoneShade); c.box(8, 80, 52, 3.4, 1, stone)
            // The stone horse at the gate.
            let h: UInt32 = 0xf1efe8, hs: UInt32 = 0xc3bfb2
            solid("M20 80V60Q16 50 26 48H40Q42 34 36 30L30 33Q24 32 25 27L36 18L39 13L42 18Q54 24 54 46Q56 56 52 62V80H46V64H27V80Z", h, hs, dx: 4); c.line("M42 19Q52 27 51 45", hs, 3.4); c.line("M20 54Q12 58 14 72", hs, 4); c.dot(35, 24, 1.7, dark); c.box(28, 46, 15, 8, 2, Self.red); c.line("M28 50H43", Self.gold, 1.6)

        case .huaqing:
            solid("M0 60Q24 22 50 38Q76 18 96 60Z", Self.pine, Self.pineShade, dx: 0, dy: 3); posts([24, 36, 60, 72], 44, 24, Self.red, 3.2); c.box(24, 48, 48, 18, 0, 0x7c231d); posts([24, 36, 48, 60, 72], 44, 24, Self.red, 3.2); eaves(48, 46, 36, 12, roof, roofShade); wall(36, 28, 24, 7, Self.red, Self.redShade); eaves(48, 30, 24, 11, roof, roofShade)
            c.box(6, 66, 84, 20, 8, stoneShade); c.box(6, 66, 84, 17, 8, stone); c.box(12, 69.5, 72, 11, 5.5, 0x4fc0c8); c.line("M20 74H34M50 77H66", 0xd2f4f4, 1.6)
            for x in [26, 48, 70] as [CGFloat] { c.line("M\(x) 68Q\(x - 6) 61 \(x) 55Q\(x + 6) 49 \(x) 42", 0xffffff, 3) }

        case .maijishan:
            let k: UInt32 = 0xc9805a, ks: UInt32 = 0x9c5a3c
            solid("M12 86Q10 40 26 20Q48 2 70 20Q86 40 84 86Z", k, ks, dx: 7, dy: 0); solid("M22 26Q46 -2 74 26Q64 18 58 24Q50 14 40 22Q32 18 22 26Z", Self.leaf, Self.leafShade, dx: 2, dy: 3)
            for (x, y) in [(28, 34), (62, 32), (24, 50), (68, 50), (26, 68), (66, 68)] as [(CGFloat, CGFloat)] { c.box(x - 4, y, 9, 10, 4, 0x5b2f1f); c.oval(x + 0.5, y + 7, 2.4, 3, ochre); c.dot(x + 0.5, y + 3.4, 1.6, ochre) }
            for (x, y, s) in [(48, 32, 1), (38, 38, 0.8), (58, 38, 0.8)] as [(CGFloat, CGFloat, CGFloat)] { let j = c.about(x, 70, sx: s, sy: s); j.solid("M\(x - 7) 70V46Q\(x - 7) 40 \(x) 40Q\(x + 7) 40 \(x + 7) 46V70Z", 0xeed3b0, 0xc8a27a, dx: 3); j.dot(x, 34, 5.2, 0xeed3b0); j.dot(x, 29, 2.2, 0x8a5a3c); j.line("M\(x - 4) 50Q\(x) 56 \(x + 4) 50", 0xc8a27a, 1.6); _ = y }
            c.line("M14 62H40M56 46H80M14 46L22 46M40 62L44 74M30 80H80", woodShade, 2); c.line("M16 59H40M56 43H78M30 77H78", wood, 1.4)
            for (x, r) in [(8, 8), (22, 6), (76, 6), (89, 8)] as [(CGFloat, CGFloat)] { ball(x, 82, r, Self.pine, Self.pineShade) }

        case .wuyuan:
            solid("M0 40Q24 16 48 32Q74 12 96 38V60H0Z", 0x8fbf9a, 0x6a9c7c, dx: 0, dy: 3)
            func house(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { wall(x, y, w, h, 0xffffff, whiteShade); c.shape("M\(x - 1) \(y + 5)V\(y - 2)H\(x + w * 0.25)V\(y - 6)H\(x + w * 0.75)V\(y - 2)H\(x + w + 1)V\(y + 5)L\(x + w * 0.75) \(y)H\(x + w * 0.25)Z", roof); c.box(x + w * 0.4, y + h - 9, w * 0.22, 9, 0.5, dark); c.box(x + w * 0.2, y + 7, 3, 3, 0.4, roof); c.box(x + w * 0.66, y + 7, 3, 3, 0.4, roof) }
            house(20, 36, 17, 26); house(56, 38, 18, 24); house(37, 44, 20, 22)
            // Rape in flower, terrace over terrace.
            for (y, k, s) in [(62, 0xffd93b, 0xd9a91a), (70, 0xffe25e, 0xe0b52a), (78, 0xffd93b, 0xd9a91a)] as [(CGFloat, UInt32, UInt32)] { solid("M0 \(y)Q26 \(y - 8) 50 \(y)Q74 \(y + 7) 96 \(y - 3)V88H0Z", k, s, dx: 0, dy: 2); c.line("M0 \(y)Q26 \(y - 8) 50 \(y)Q74 \(y + 7) 96 \(y - 3)", Self.leaf, 2) }
            tree(12, 46, 8); tree(84, 46, 8)

        case .gubei:
            solid("M0 50Q18 14 36 24Q58 4 78 20Q92 26 96 46V70H0Z", 0x7fae7a, 0x5b8a5c, dx: 0, dy: 3)
            c.line("M2 40Q18 16 36 24Q56 6 76 20L94 36", 0x9d8a68, 6); c.line("M2 38Q18 14 36 22Q56 4 76 18L94 34", 0xd9c79c, 3); for (x, y) in [(18, 12), (50, 2), (78, 9)] as [(CGFloat, CGFloat)] { c.box(x - 6, y + 2, 12, 13, 1, 0x9d8a68); c.box(x - 6, y + 2, 9, 13, 1, 0xd9c79c); c.box(x - 2, y + 6, 3.4, 5, 1.5, dark) }
            pond(74); for (x, y, w) in [(4, 52, 26), (34, 48, 28), (66, 52, 26)] as [(CGFloat, CGFloat, CGFloat)] { wall(x, y, w, 25, 0xb4aea2, 0x8a8478); eaves(x + w / 2, y + 2, w * 0.62, 9, roof, roofShade); c.box(x + 5, y + 8, 6, 7, 1, 0xffdf8c); c.box(x + w - 11, y + 8, 6, 7, 1, 0xffdf8c); lantern(x + w / 2, y + 10, 2.8) }

        case .cityGod:
            c.oval(48, 86, 45, 3, stoneShade); wall(8, 48, 80, 37, Self.red, Self.redShade); eaves(48, 50, 47, 13, roof, roofShade); wall(28, 28, 40, 10, Self.red, Self.redShade); c.box(34, 29, 28, 8, 1, 0x23447c); c.line("M39 33H57", Self.gold, 2.4); eaves(48, 30, 30, 13, roof, roofShade); c.line("M31 16H65", roofShade, 3); solid("M30 16Q26 8 34 6Q34 12 38 16Z", Self.gold, Self.goldShade, dx: 2); solid("M66 16Q70 8 62 6Q62 12 58 16Z", Self.gold, Self.goldShade, dx: 2)
            for x in [14, 72] as [CGFloat] { c.box(x, 58, 10, 26, 1, dark); c.box(x + 1.5, 60, 7, 9, 0.5, ochre) }; c.box(32, 56, 32, 28, 0, dark); lantern(28, 60, 4); lantern(68, 60, 4)
            // Incense in the bronze burner.
            solid("M36 66H60L57 80H39Z", 0xb08a45, 0x7f612c); c.box(34, 63, 28, 4, 2, Self.gold); c.line("M40 80L38 86M56 80L58 86", 0x7f612c, 3.4); c.line("M43 63V54M48 63V51M53 63V54", Self.red, 1.6); c.line("M48 49Q43 44 48 39Q53 34 48 29", 0xe9edf0, 2.6)

        case .nanjingRoad:
            for (x, y, w, k, s) in [(2, 24, 22, 0xe6d5b0, 0xbfa877), (72, 18, 22, 0xd9a78a, 0xb07d60), (24, 38, 16, 0xc3d6e0, 0x8fa9b8), (57, 34, 16, 0xe6d5b0, 0xbfa877)] as [(CGFloat, CGFloat, CGFloat, UInt32, UInt32)] { wall(x, y, w, 60 - y + 20, k, s); var j = y + 5; while j < 64 { c.line("M\(x + 3) \(j)H\(x + w - 6)", 0x6b7f8c, 2); j += 6 } }
            c.shape("M24 86L40 60H56L74 86Z", 0xd9d2c8); c.box(0, 82, 96, 5, 1, 0xbdb4a8)
            for (x, y, h, k) in [(20, 28, 28, 0xe2574c), (30, 42, 20, 0x3d7fd0), (62, 38, 22, 0x2ba58a), (69, 22, 30, 0xe8508a)] as [(CGFloat, CGFloat, CGFloat, UInt32)] { c.box(x, y, 7, h, 1.6, Self.gold); c.box(x + 1, y + 1, 5, h - 2, 1, k); var j = y + 5; while j < y + h - 3 { c.box(x + 2.2, j, 2.6, 3, 0.4, 0xffffff); j += 5.4 } }
            // The little sightseeing train.
            c.box(20, 66, 56, 17, 5, 0xa8232f); c.box(20, 66, 53, 14, 5, 0xe2434a); c.box(20, 64, 54, 4, 2, 0xffffff); for x in [25, 37, 49, 61] as [CGFloat] { c.box(x, 69, 9, 7, 1.4, 0xd8f0fa) }; for x in [30, 44, 58, 68] as [CGFloat] { c.dot(x, 83, 3.4, dark); c.dot(x, 83, 1.3, stone) }

        case .xintiandi:
            let brick: UInt32 = 0x8f8f93, line: UInt32 = 0xb65a42; c.oval(48, 86, 45, 3, stoneShade)
            wall(6, 34, 84, 51, brick, 0x6b6b70); for y in [40, 50, 60, 70, 80] as [CGFloat] { c.line("M7 \(y)H85", line, 2) }; solid("M2 34L14 20H82L94 34Z", 0xb65a42, 0x8a3f2c, dx: 3, dy: 2); for x in [22, 66] as [CGFloat] { wall(x, 16, 9, 12, brick, 0x6b6b70) }
            for x in [11, 71] as [CGFloat] { c.box(x, 44, 13, 17, 1.4, 0xf1e8d6); c.box(x + 1.6, 45.6, 9.8, 13.8, 1, 0xffdf8c); c.line("M\(x + 6.5) 45V60M\(x + 1) 52H\(x + 12)", woodShade, 1.4) }
            // A stone-framed gate, a shikumen, with a carved arch above.
            solid("M30 85V46H66V85Z", 0xd9d2c2, 0xaaa28f, dx: 4, dy: 0); solid("M27 47Q30 26 48 26Q66 26 69 47Z", 0xe6dfcf, 0xb6ae9b, dx: 4); c.shape("M33 44Q36 31 48 31Q60 31 63 44Z", line); c.line("M41 42Q48 33 55 42M48 32V42", 0xf1e8d6, 1.8); c.box(36, 52, 24, 33, 1, 0x33302f); c.line("M48 52V85", 0x6b5a4c, 1.4); c.dot(44, 69, 2, Self.gold); c.dot(52, 69, 2, Self.gold)
            c.line("M78 85V74", Self.bark, 2); c.shape("M68 74Q78 62 88 74Z", 0x2b7a6a); c.box(8, 78, 12, 7, 2, wood); ball(14, 75, 6, Self.leaf, Self.leafShade)

        case .zhujiajiao:
            wall(4, 32, 22, 30, white, whiteShade); eaves(15, 34, 17, 10, roof, roofShade); wall(72, 30, 22, 32, white, whiteShade); eaves(83, 32, 17, 10, roof, roofShade); c.box(9, 42, 5, 7, 0.5, dark); c.box(77, 41, 5, 7, 0.5, dark); pond(66)
            // Five arches, the middle one the highest.
            solid("M0 72L18 58L40 40Q48 36 56 40L78 58L96 72V78H90Q90 68 84 68Q78 68 78 78H74Q74 60 66 60Q59 60 59 78H57Q57 52 48 52Q39 52 39 78H37Q37 60 30 60Q22 60 22 78H18Q18 68 12 68Q6 68 6 78H0Z", stone, stoneShade, dx: 3, dy: 3); c.line("M2 69L18 56L40 38Q48 34 56 38L78 56L94 69", 0xe4e7e8, 2.4); for x in [40, 48, 56] as [CGFloat] { c.box(x - 1, 31 + abs(x - 48) * 0.3, 2, 5, 0.6, stone) }
            solid("M34 78Q48 83 64 77L59 87H39Z", woodShade, dark, dx: 3); solid("M41 78Q49 67 57 78Z", ochre, ochreShade, dx: 3); c.line("M66 88L60 68", Self.bark, 1.8)

        case .hefang:
            c.oval(48, 86, 45, 3, stoneShade); wall(6, 48, 84, 37, wood, woodShade); wall(16, 24, 64, 14, wood, woodShade); for x in [21, 35, 49, 63] as [CGFloat] { c.box(x, 26, 10, 10, 1, 0xf4dca8); c.line("M\(x + 5) 26V36M\(x) 31H\(x + 10)", woodShade, 1) }; eaves(48, 26, 41, 13, roof, roofShade); eaves(48, 50, 48, 12, roof, roofShade)
            c.box(12, 58, 72, 26, 0, 0x5c3c29); c.box(30, 51, 36, 8, 1.4, 0x33302f); c.line("M36 55H60", Self.gold, 2.6); posts([13, 34, 62, 83], 52, 33, 0xb4452f, 3.4)
            // A shop's banner, and a long-spouted copper teapot.
            c.line("M88 20V84", Self.bark, 2); c.shape("M72 58H84V80L78 76L72 80Z", Self.gold); c.oval(78, 66, 3.4, 4, Self.red); for x in [20, 27] as [CGFloat] { c.box(x - 2.6, 72, 6, 12, 1, ochre) }
            solid("M36 84Q34 66 48 66Q62 66 58 84Z", 0xd98a4a, 0xa8602a); c.line("M57 78Q68 74 72 54", 0xd98a4a, 3); c.line("M37 76Q26 72 34 64Q42 58 48 64", 0xa8602a, 2.6); c.dot(48, 64.5, 2.6, 0xa8602a); lantern(24, 62, 4)

        case .nanxun:
            // Merchants' houses here mix brick arches from the West with water-town walls.
            wall(4, 38, 34, 38, white, whiteShade); c.shape("M2 44V34H11V28H20V22H28V28H35V34H40V44L34 38H8Z", roof); c.box(12, 48, 6, 8, 0.6, dark); c.box(26, 48, 6, 8, 0.6, dark); c.box(18, 60, 8, 16, 1, woodShade)
            wall(42, 32, 50, 44, 0xb65a42, 0x8a3f2c); solid("M39 32L48 20H86L95 32Z", roof, roofShade, dx: 3); c.box(42, 52, 50, 3, 0, 0xf1e8d6); for x in [46, 58, 70, 81] as [CGFloat] { c.box(x, 37, 8, 13, 4, 0xf1e8d6); c.box(x + 1.4, 38.6, 5.2, 11.4, 2.6, 0x3f6f6a); c.box(x, 58, 8, 18, 4, 0xf1e8d6); c.box(x + 1.4, 59.6, 5.2, 16.4, 2.6, dark) }
            pond(74); solid("M20 80Q36 85 56 79L50 87H26Z", woodShade, dark, dx: 3); c.line("M58 88L50 70", Self.bark, 1.8); c.line("M94 74Q90 52 78 56M94 70Q84 62 76 68", Self.leaf, 3)

        case .wangxian:
            c.box(4, 4, 88, 82, 16, 0x2f4a70); solid("M4 86V26Q12 8 28 14Q40 20 40 40L46 86Z", 0x8a8f94, 0x646a72); solid("M92 86V18Q80 4 66 14Q56 24 58 44L52 86Z", 0x8a8f94, 0x646a72)
            c.shape("M44 30H54L58 78H42Z", 0xdff3fa); c.line("M47 34L46 74M51 34L53 74", 0xa5d8ea, 1.8); solid("M4 80Q48 70 92 80V74Q92 86 78 86H18Q4 86 4 74Z", 0x3fa9b8, 0x27808f, dx: 0, dy: 2)
            // Houses hold on to the cliffs, lit at dusk.
            for (x, y, w) in [(12, 34, 18), (20, 58, 20), (68, 28, 18), (62, 54, 20)] as [(CGFloat, CGFloat, CGFloat)] { c.line("M\(x + 3) \(y + 12)L\(x + 7) \(y + 19)M\(x + w - 3) \(y + 12)L\(x + w - 7) \(y + 19)", woodShade, 2); wall(x, y, w, 12, wood, woodShade); c.box(x + 3, y + 4, 4, 6, 0.6, 0xffdf8c); c.box(x + w - 7, y + 4, 4, 6, 0.6, 0xffdf8c); eaves(x + w / 2, y + 2, w * 0.68, 9, roof, roofShade); c.box(x - 1, y + 11, w + 2, 2, 0.5, ochreShade) }
            c.line("M38 50Q48 56 60 48", ochreShade, 2); for (x, y) in [(14, 16), (76, 10), (86, 44), (10, 72)] as [(CGFloat, CGFloat)] { ball(x, y, 5, Self.leaf, Self.leafShade) }

        case .jingzhou:
            pond(76); wall(2, 46, 92, 34, 0x9aa1a4, 0x70777b); for i in 0..<9 { c.box(2 + CGFloat(i) * 10.4, 41, 7, 6, 0.5, 0x9aa1a4) }; c.line("M6 54H26M10 61H24M6 68H22M70 54H90M72 61H88M74 68H90", 0x7f868a, 1.6)
            solid("M38 80V66Q38 56 48 56Q58 56 58 66V80Z", dark, 0x2e2018, dx: 3); wall(26, 28, 44, 14, Self.red, Self.redShade); for x in [31, 41, 51, 60] as [CGFloat] { c.box(x, 31, 5, 8, 1, 0xf4dca8) }; eaves(48, 30, 32, 11, roof, roofShade); wall(34, 13, 28, 7, Self.red, Self.redShade); eaves(48, 15, 22, 10, roof, roofShade)
            c.line("M12 41V24M84 41V24", Self.bark, 1.8); c.shape("M12 24H23L20 29L23 34H12Z", Self.red); c.shape("M84 24H95L92 29L95 34H84Z", Self.red)

        case .shuhe:
            solid("M10 34L30 12L46 28L62 8L88 36V50H10Z", 0x8aa0b0, 0x657a8a, dx: 6, dy: 0); c.shape("M22 21L30 12L38 20L32 19L28 23Z", white); c.shape("M53 19L62 8L72 18L65 17L60 22Z", white)
            wall(4, 46, 34, 30, 0xd9b88a, 0xb08e60); wall(58, 46, 34, 30, 0xd9b88a, 0xb08e60); eaves(21, 48, 23, 11, roof, roofShade); eaves(75, 48, 23, 11, roof, roofShade); for x in [9, 63] as [CGFloat] { c.box(x, 54, 9, 10, 1, wood); c.box(x + 13, 54, 9, 22, 1, dark) }
            // A mule from the tea road on the bridge.
            pond(76); solid("M20 82Q34 66 48 66Q62 66 76 82L68 84Q58 74 48 74Q38 74 28 84Z", stone, stoneShade, dx: 2); solid("M36 68V56Q36 50 44 50H54L60 42L66 45L64 50L60 52V68H56V60H41V68Z", 0x8a5a35, 0x643f22, dx: 3); c.box(40, 46, 13, 9, 2, Self.leaf); c.line("M44 46V55M49 46V55", Self.leafShade, 1.2); c.line("M60 42L59 37M63 43L64 38", 0x643f22, 2)

        case .baisha:
            solid("M8 46L48 4L90 46V54H8Z", 0x8aa0b0, 0x657a8a, dx: 12, dy: 0); solid("M27 26L48 4L69 25L60 22L52 30L44 22L36 29Z", 0xffffff, 0xccdbe6, dx: 8, dy: 0); c.oval(48, 86, 45, 3, stoneShade)
            wall(8, 54, 80, 31, 0xd9b88a, 0xb08e60); solid("M2 56L10 44H86L94 56Z", roof, roofShade, dx: 3, dy: 2); c.box(36, 60, 24, 25, 1, wood); c.box(39, 63, 8, 22, 1, dark); c.box(49, 63, 8, 22, 1, dark)
            // Its old wall paintings.
            for (x, k) in [(13, 0x3f8f83), (66, 0xb4452f)] as [(CGFloat, UInt32)] { c.box(x, 61, 17, 17, 1, Self.gold); c.box(x + 1.6, 62.6, 13.8, 13.8, 0.6, k); c.dot(x + 8.5, 67, 2.6, 0xffe9b8); c.oval(x + 8.5, 73, 4.6, 3, 0xffe9b8) }

        case .daliTown:
            solid("M0 44Q16 18 34 30Q56 8 76 28Q88 24 96 42V60H0Z", 0x7fa3a8, 0x5c8086, dx: 0, dy: 3); wall(4, 50, 88, 35, 0xb4aea2, 0x8a8478); for i in 0..<9 { c.box(4 + CGFloat(i) * 10.1, 45, 6.6, 6, 0.5, 0xb4aea2) }
            solid("M38 85V68Q38 58 48 58Q58 58 58 68V85Z", dark, 0x2e2018, dx: 3); c.box(37, 51, 22, 5.4, 1, white); c.line("M41 53.7H55", 0x3a5f9a, 2); wall(24, 32, 48, 14, white, whiteShade); posts([26, 36, 60, 70], 32, 14, Self.red, 2.8); c.box(40, 34, 16, 12, 1, 0x7c231d); eaves(48, 34, 34, 12, roof, roofShade); wall(34, 17, 28, 6, Self.red, Self.redShade); eaves(48, 19, 23, 11, roof, roofShade)
            for (x, y) in [(10, 82), (18, 84), (78, 84), (87, 82)] as [(CGFloat, CGFloat)] { ball(x, y, 5.5, 0xf07fae, 0xc9548a) }

        case .xijiang:
            solid("M0 86Q4 40 30 22Q48 8 66 22Q92 40 96 86Z", Self.leaf, Self.leafShade, dx: 4, dy: 3)
            // Stilt houses up the whole slope.
            for (y, xs) in [(26, [48]), (40, [34, 60]), (54, [24, 48, 72]), (69, [14, 37, 60, 83])] as [(CGFloat, [CGFloat])] { for x in xs { c.line("M\(x - 7) \(y + 8)V\(y + 13)M\(x + 7) \(y + 8)V\(y + 13)", woodShade, 1.8); wall(x - 9, y, 18, 9, wood, woodShade); c.box(x - 5.5, y + 2.6, 4, 4, 0.5, 0xffdf8c); c.box(x + 1.5, y + 2.6, 4, 4, 0.5, 0xffdf8c); eaves(x, y + 2, 13, 8, roof, roofShade) } }
            c.line("M4 86Q28 82 48 86Q70 90 92 85", water, 4)

        case .datang:
            c.box(4, 6, 88, 80, 14, 0x2b2350); for (x, y) in [(16, 18), (80, 16), (70, 26), (26, 30)] as [(CGFloat, CGFloat)] { c.dot(x, y, 1.2, 0xffe9b8) }
            wall(16, 50, 64, 28, Self.red, Self.redShade); for x in [21, 32, 57, 68] as [CGFloat] { c.box(x, 56, 7, 20, 1, 0xffdf8c) }; c.box(43, 56, 10, 22, 1, dark); eaves(48, 52, 42, 12, roof, roofShade); wall(28, 30, 40, 11, Self.red, Self.redShade); for x in [32, 40, 48, 56] as [CGFloat] { c.box(x, 32, 5, 7, 0.6, 0xffdf8c) }; eaves(48, 32, 30, 12, roof, roofShade); c.line("M6 49Q48 57 90 49M19 29Q48 36 77 29M31 20H65", Self.gold, 1.8)
            c.box(8, 78, 80, 5, 2, 0x4a3f80); for x in [12, 26, 70, 84] as [CGFloat] { c.line("M\(x) 80V68", Self.goldShade, 1.6); c.oval(x, 66, 3.4, 4.4, 0xff9a4a); c.oval(x, 66, 1.8, 3, 0xffe9b8) }

        case .threeLanes:
            // White gables that rise and fall like a saddle.
            c.oval(48, 86, 45, 3, stoneShade); for (x, y, w) in [(3, 40, 30), (63, 40, 30), (28, 30, 40)] as [(CGFloat, CGFloat, CGFloat)] {
                solid("M\(x) 85V\(y + 8)Q\(x + w * 0.1) \(y) \(x + w * 0.24) \(y + 1)Q\(x + w * 0.32) \(y - 14) \(x + w / 2) \(y - 14)Q\(x + w * 0.68) \(y - 14) \(x + w * 0.76) \(y + 1)Q\(x + w * 0.9) \(y) \(x + w) \(y + 8)V85Z", white, whiteShade, dx: 4, dy: 0)
                c.line("M\(x) \(y + 7)Q\(x + w * 0.1) \(y) \(x + w * 0.24) \(y + 1)Q\(x + w * 0.32) \(y - 14) \(x + w / 2) \(y - 14)Q\(x + w * 0.68) \(y - 14) \(x + w * 0.76) \(y + 1)Q\(x + w * 0.9) \(y) \(x + w) \(y + 7)", roof, 3.4) }
            c.box(38, 56, 20, 29, 1, dark); c.box(40, 58, 7.4, 27, 0.6, 0x7a2a22); c.box(48.6, 58, 7.4, 27, 0.6, 0x7a2a22); eaves(48, 56, 16, 8, roof, roofShade); lantern(33, 62, 3.4); lantern(63, 62, 3.4); for x in [12, 76] as [CGFloat] { c.box(x, 54, 8, 9, 1, roof); c.line("M\(x + 4) 54V63M\(x) 58.5H\(x + 8)", white, 1) }; tree(9, 74, 6)

        case .jinli:
            c.oval(48, 86, 45, 3, stoneShade); posts([12, 34, 62, 84], 40, 45, woodShade, 4.4); wall(12, 48, 22, 37, wood, woodShade); wall(62, 48, 22, 37, wood, woodShade); for x in [16, 66] as [CGFloat] { c.box(x, 54, 13, 15, 1, 0xffdf8c); c.line("M\(x + 6.5) 54V69M\(x) 61.5H\(x + 13)", woodShade, 1.4) }
            eaves(22, 48, 21, 12, roof, roofShade); eaves(74, 48, 21, 12, roof, roofShade); c.box(32, 34, 32, 10, 1, dark); c.line("M39 39H57", Self.gold, 3); eaves(48, 34, 28, 15, roof, roofShade); c.line("M48 19V13", roofShade, 3)
            // Strings of lanterns down the street.
            for (x, y) in [(40, 52), (48, 55), (56, 52), (40, 64), (48, 67), (56, 64)] as [(CGFloat, CGFloat)] { lantern(x, y, 3.4) }; c.shape("M34 86L42 74H54L62 86Z", stone)

        case .kuanzhai:
            c.oval(48, 86, 45, 3, stoneShade); wall(2, 36, 92, 49, 0x8b9094, 0x686d71); for y in [44, 52, 60, 68, 76] as [CGFloat] { c.line("M4 \(y)H90", 0x787d81, 1) }; solid("M0 28H96V38H0Z", roof, roofShade, dx: 0, dy: 3)
            solid("M26 85V40H70V85Z", 0xa5a9ab, 0x7b8084, dx: 4, dy: 0); eaves(48, 42, 30, 15, roof, roofShade); c.box(34, 50, 28, 35, 1, dark); c.box(36, 52, 11.6, 33, 0.6, 0x9c3229); c.box(48.6, 52, 11.6, 33, 0.6, 0x9c3229); c.dot(45, 68, 2, Self.gold); c.dot(51.4, 68, 2, Self.gold); lantern(30, 56, 3.8); lantern(66, 56, 3.8)
            // Tea in a lidded bowl, as Chengdu drinks it.
            c.box(74, 74, 18, 3, 1, woodShade); c.line("M77 76V85M89 76V85", woodShade, 2); c.shape("M78 67H88Q88 74 83 74Q78 74 78 67Z", 0xffffff); c.line("M79 70H87", 0x3a6fb5, 1.4); c.shape("M77.5 66Q83 61 88.5 66Z", 0xe8eef2); c.box(6, 72, 12, 13, 2, 0xb0673e); ball(12, 66, 8, Self.leaf, Self.leafShade)

        case .nanluogu:
            c.oval(48, 86, 45, 3, stoneShade); wall(2, 46, 60, 39, 0x9a9fa2, 0x73787b); solid("M0 40H64V49H0Z", roof, roofShade, dx: 0, dy: 3); c.box(14, 54, 22, 31, 1, 0x7a2a22); c.box(16, 56, 8.6, 29, 0.6, Self.red); c.box(25.4, 56, 8.6, 29, 0.6, Self.red); eaves(25, 54, 17, 9, roof, roofShade); tree(56, 28, 15)
            // A rickshaw waits by the gate.
            c.dot(58, 76, 9.5, dark); c.dot(58, 76, 7.6, 0xd9dee0); c.line("M58 68V84M50 76H66M52.4 70.4L63.6 81.6M63.6 70.4L52.4 81.6", dark, 1); c.dot(86, 78, 7.5, dark); c.dot(86, 78, 5.6, 0xd9dee0); solid("M46 66H68V56H72V70H48Z", Self.red, Self.redShade, dx: 3); solid("M44 56Q46 42 62 42Q74 43 74 54Z", Self.red, Self.redShade); c.line("M72 68L86 78M80 73L82 60H88", dark, 2.4)

        case .qianmen:
            c.oval(48, 86, 45, 3, stoneShade); wall(4, 54, 88, 31, 0x8f9599, 0x696f73); for i in 0..<9 { c.box(4 + CGFloat(i) * 10.1, 49, 6.6, 6, 0.5, 0x8f9599) }; solid("M37 85V70Q37 60 48 60Q59 60 59 70V85Z", dark, 0x2e2018, dx: 3)
            wall(17, 35, 62, 15, 0x7c231d, 0x5b1d18); posts([18, 28, 38, 48, 58, 68, 78], 34, 16, Self.red, 3); eaves(48, 36, 42, 11, 0x5a7a68, 0x3d5a4a); wall(24, 19, 48, 8, 0x7c231d, 0x5b1d18); posts([25, 34, 43, 53, 62, 71], 18, 9, Self.red, 2.6); c.box(24, 18, 48, 2.6, 0, 0x2f7fd6); eaves(48, 20, 34, 13, 0x5a7a68, 0x3d5a4a); c.line("M29 7H67", 0x3d5a4a, 3)

        case .art798:
            // A saw-toothed factory roof, and something bright in the yard.
            wall(4, 46, 74, 38, 0xc4643f, 0x964527); for x in [4, 29, 54] as [CGFloat] { solid("M\(x) 47V26Q\(x + 14) 28 \(x + 25) 47Z", 0xd98060, 0x964527, dx: 3); c.shape("M\(x + 2) 44V31L\(x + 8) 33V44Z", 0xd8f0fa) }; solid("M80 84V14H90V84Z", 0xb65a42, 0x8a3f2c, dx: 3, dy: 0); c.box(78, 12, 14, 5, 1, 0x8a3f2c); c.line("M85 9Q80 4 86 0", 0xe9edf0, 3)
            c.box(10, 54, 13, 12, 1, 0x9cc4dc); c.line("M16.5 54V66M10 60H23", 0xf1efe8, 1.4); c.box(30, 53, 34, 13, 1.4, 0xffffff)
            c.line("M35 56H41L37.5 63", Self.red, 2.2); c.dot(47, 58, 3.4, Self.red); c.dot(47, 58, 1.3, 0xffffff); c.line("M49.4 58.6Q49.4 62.6 46 63", Self.red, 2.1); c.dot(57, 57.6, 2.8, Self.red); c.dot(57, 61.6, 3, Self.red); c.dot(57, 57.6, 1, 0xffffff); c.dot(57, 61.7, 1.1, 0xffffff)
            c.oval(48, 86, 44, 3, stoneShade); solid("M36 86Q32 72 42 72H58L64 66V60L69 64L74 60V70Q74 76 68 78L66 86H60V80H44V86Z", 0xf2c12e, 0xc9951a); c.dot(68, 67, 1.4, dark); c.line("M37 74Q30 70 32 64", 0xf2c12e, 3)

        case .yuelu:
            solid("M0 56Q20 16 50 26Q80 14 96 54V70H0Z", Self.pine, Self.pineShade, dx: 0, dy: 3); c.oval(48, 86, 45, 3, stoneShade); wall(6, 50, 84, 35, white, whiteShade); solid("M2 44H94L92 54H4Z", roof, roofShade, dx: 2, dy: 3); solid("M28 46V38L36 30H60L68 38V46Z", white, whiteShade, dx: 3); c.line("M27 39L36 30H60L69 39", roof, 3.4)
            c.box(34, 40, 28, 9, 1, dark); c.line("M39 44.5H57", Self.gold, 2.8); c.box(38, 56, 20, 29, 1, dark); posts([35, 61], 54, 31, stone, 3.6); c.box(29.6, 58, 3.4, 18, 0.6, dark); c.box(63, 58, 3.4, 18, 0.6, dark); c.line("M31.3 61V73M64.7 61V73", Self.gold, 1.2)
            // An open book for the thousand years of lessons.
            c.shape("M36 78Q42 74 48 78Q54 74 60 78V88Q54 84 48 88Q42 84 36 88Z", 0xfff6dc); c.line("M48 78V88M39 80Q42 78.6 45 80M39 83Q42 81.6 45 83M51 80Q54 78.6 57 80M51 83Q54 81.6 57 83", 0xb09a6a, 1)

        case .langzhong:
            pond(74); for (x, y, w) in [(2, 54, 24), (70, 54, 24)] as [(CGFloat, CGFloat, CGFloat)] { wall(x, y, w, 22, white, whiteShade); eaves(x + w / 2, y + 2, w * 0.66, 9, roof, roofShade); c.box(x + 8, y + 9, 8, 12, 1, wood) }
            // The tower at the town's middle.
            wall(32, 58, 32, 18, wood, woodShade); c.box(42, 62, 12, 14, 5, dark); eaves(48, 60, 25, 9, roof, roofShade); wall(35, 40, 26, 12, wood, woodShade); for x in [38, 46, 54] as [CGFloat] { c.box(x, 43, 5, 7, 0.6, 0xf4dca8) }; eaves(48, 42, 21, 9, roof, roofShade); wall(38, 24, 20, 10, wood, woodShade); c.box(42, 26, 12, 6, 0.6, 0xf4dca8); eaves(48, 26, 17, 11, roof, roofShade); c.line("M48 15V8", Self.goldShade, 2.6); c.dot(48, 8, 2.4, Self.gold)

        case .taierzhuang:
            pond(68); wall(6, 40, 26, 30, 0x9aa1a4, 0x70777b); eaves(19, 42, 18, 10, roof, roofShade); wall(64, 40, 26, 30, 0x9aa1a4, 0x70777b); eaves(77, 42, 18, 10, roof, roofShade); for x in [10, 21, 68, 79] as [CGFloat] { c.box(x, 48, 6, 9, 1, 0xffdf8c) }
            solid("M20 74Q34 54 48 54Q62 54 76 74L70 77Q62 64 48 64Q34 64 26 77Z", 0xe4e7e8, stoneShade, dx: 2, dy: 3); posts([36, 48, 60], 44, 14, Self.red, 2.4); eaves(48, 45, 18, 11, roof, roofShade); c.line("M48 34V28", roofShade, 2.4)
            for x in [12, 84] as [CGFloat] { lantern(x, 62, 3.4) }; solid("M8 80H34L30 87H12Z", woodShade, dark, dx: 2); solid("M13 80V73Q21 68 29 73V80Z", ochre, ochreShade, dx: 2)

        case .huangyao:
            for (x, y, w) in [(16, 20, 15), (46, 8, 15), (78, 18, 16)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x - w) 62Q\(x - w * 0.9) \(y) \(x) \(y)Q\(x + w * 0.9) \(y) \(x + w) 62Z", 0x7fb08a, 0x5b8c6c) }
            wall(50, 48, 40, 26, 0xc9ae84, 0x9f8459); solid("M46 50L54 40H86L94 50Z", roof, roofShade, dx: 3); c.box(56, 56, 9, 18, 1, dark); c.box(72, 56, 10, 9, 1, wood); pond(72)
            // The great banyan over the river stones.
            c.line("M24 78Q28 60 24 48M24 60Q14 54 12 46M25 58Q36 52 38 44", Self.bark, 5); for (x, y, r) in [(24, 36, 15), (10, 42, 10), (39, 40, 11), (30, 26, 10)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }; for x in [44, 55, 66, 77] as [CGFloat] { c.box(x, 78, 8, 5, 1.6, stoneShade); c.box(x, 78, 8, 3, 1.4, stone) }

        case .qingyan:
            solid("M0 56Q24 26 50 38Q76 24 96 52V70H0Z", 0x7fb08a, 0x5b8c6c, dx: 0, dy: 3); wall(6, 50, 84, 35, 0xa9b7ae, 0x7c8a82); c.line("M10 57H28M16 64H32M10 71H26M14 78H32M66 57H86M64 64H80M68 71H86M64 78H82", 0x8d9b93, 1.8); for i in 0..<8 { c.box(6 + CGFloat(i) * 11, 45, 7, 6, 0.5, 0xa9b7ae) }
            solid("M36 85V68Q36 57 48 57Q60 57 60 68V85Z", dark, 0x2e2018, dx: 3); wall(26, 32, 44, 13, wood, woodShade); for x in [30, 39, 48, 57] as [CGFloat] { c.box(x, 35, 7, 7, 0.6, 0xf4dca8) }; eaves(48, 34, 33, 13, roof, roofShade); c.line("M32 21H64", roofShade, 3); lantern(31, 62, 3.8); lantern(65, 62, 3.8)

        case .southPutuo:
            solid("M0 58Q14 22 34 28Q52 8 72 24Q90 28 96 56V74H0Z", 0x93a08f, 0x6b7868, dx: 3, dy: 3); for (x, y, r) in [(12, 48, 8), (30, 32, 7), (68, 28, 7), (86, 46, 8)] as [(CGFloat, CGFloat, CGFloat)] { ball(x, y, r, Self.leaf, Self.leafShade) }
            c.box(12, 76, 72, 9, 1, stoneShade); c.box(12, 76, 72, 6, 1, 0xe4e7e8); posts([18, 30, 66, 78], 52, 24, Self.red, 3.4); c.box(18, 54, 60, 22, 0, 0x7c231d); posts([18, 30, 42, 54, 66, 78], 52, 24, Self.red, 3.4)
            // Southern roofs, their ridges swept up at the ends.
            func swept(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) { solid("M\(x - w * 0.7) \(y - h - 5)Q\(x) \(y - h + 4) \(x + w * 0.7) \(y - h - 5)L\(x + w) \(y - 5)Q\(x) \(y + 4) \(x - w) \(y - 5)Z", 0xe08a3a, 0xb5631f); c.line("M\(x - w * 0.7) \(y - h - 5)Q\(x) \(y - h + 4) \(x + w * 0.7) \(y - h - 5)", 0x2b8a7a, 3) }
            swept(48, 54, 40, 11); wall(30, 34, 36, 8, Self.red, Self.redShade); swept(48, 36, 27, 11); c.oval(48, 86, 45, 2.4, 0x5fae6a)

        case .danba:
            solid("M0 60Q18 24 40 36Q64 12 96 52V84H0Z", Self.leaf, Self.leafShade, dx: 0, dy: 3)
            for (x, y, w) in [(22, 10, 13), (72, 18, 12), (50, 28, 10)] as [(CGFloat, CGFloat, CGFloat)] { solid("M\(x - w * 0.7) 80L\(x - w * 0.45) \(y)H\(x + w * 0.45)L\(x + w * 0.7) 80Z", 0xc2ab88, 0x957e5c, dx: 4, dy: 0); var j = y + 8; while j < 72 { c.box(x - 1.4, j, 2.8, 4.4, 0.4, dark); j += 13 } }
            // Houses with a white-tipped corner to each roof.
            for (x, y, w) in [(4, 62, 30), (58, 60, 34), (32, 68, 28)] as [(CGFloat, CGFloat, CGFloat)] { wall(x, y, w, 85 - y, 0xe9dcc3, 0xc0ac88); c.box(x, y, w, 3.4, 0, maroon); c.box(x, y + 3.4, w, 1.8, 0, 0x33302f); c.shape("M\(x) \(y)V\(y - 6)L\(x + 5) \(y)Z", 0xffffff); c.shape("M\(x + w) \(y)V\(y - 6)L\(x + w - 5) \(y)Z", 0xffffff); c.box(x + 5, y + 8, 5, 6, 0.5, dark); c.box(x + w - 11, y + 8, 5, 6, 0.5, dark) }
        default: break
        }
    }
}
