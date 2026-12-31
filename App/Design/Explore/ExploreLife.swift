import SwiftUI

/// Explore's food, crafts and animals.
extension ExploreArt {
    func drawLife(_ c: GraphicsContext) {
        func solid(_ d: String, _ lit: UInt32, _ shade: UInt32, dx: CGFloat = 5, dy: CGFloat = 1.5) { c.solid(d, lit, shade, dx: dx, dy: dy) }
        func ball(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ lit: UInt32, _ shade: UInt32) { Flat.ball(c, x, y, r, lit, shade) }
        let china: UInt32 = 0xf8f6f0, chinaShade: UInt32 = 0xd6d2c6, blue: UInt32 = 0x2f62b5

        switch self {
        case .pekingDuck:
            let skin: UInt32 = 0xc9692c, skinShade: UInt32 = 0x98451a, shine: UInt32 = 0xe89a52
            c.oval(48, 80, 45, 9, chinaShade); c.oval(48, 78, 45, 9, china); c.oval(48, 77.5, 35, 6, 0xe7e2d5)
            for (x, y, t) in [(12, 74, -50), (18, 70, -30), (84, 74, 50), (78, 70, 30)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: t).oval(x, y, 4, 9, Self.leaf) }
            solid("M60 50Q72 44 74 30Q74 20 82 19Q90 20 89 28Q86 50 68 66Z", skin, skinShade, dx: 3)
            ball(82, 22, 7.5, skin, skinShade); c.shape("M87 19L96 22.5Q95 26 87 26Z", 0xe8a03c); c.dot(83, 20.5, 1.4, 0x4a1f0c)
            solid("M12 62Q8 38 38 36Q66 36 76 56Q78 74 60 78H28Q14 76 12 62Z", skin, skinShade, dx: 8, dy: 4)
            solid("M12 58L3 50Q2 45 8 46L20 51Z", skin, skinShade, dx: 2)
            solid("M30 56Q46 48 60 58Q56 71 42 70Q32 68 30 56Z", 0xb65a22, 0x8a3d15, dx: 4, dy: 2)
            c.line("M22 48Q30 41 42 41", shine, 3.4); c.line("M50 42.5H51", shine, 3.4)
            solid("M58 70L72 66Q78 64 79 69Q79 73 73 73L60 78Z", skin, skinShade, dx: 2); c.line("M76 69L85 67", china, 3.4); c.dot(86.5, 65.5, 2.4, china); c.dot(87, 68.6, 2.4, china)

        case .hotpot:
            let metal: UInt32 = 0xc3ccd2, metalShade: UInt32 = 0x929ea6, chilli: UInt32 = 0xd8372a, chilliShade: UInt32 = 0xab261d, broth: UInt32 = 0xf7e6bf
            c.box(26, 76, 44, 12, 3, 0x55606a); c.box(26, 76, 44, 5, 2.5, 0x6f7c87); c.line("M34 83L36 78L38 83M46 83L48 77L50 83M58 83L60 78L62 83", 0xf59b2f, 2.6)
            solid("M6 48H90Q88 78 66 79H30Q8 78 6 48Z", metal, metalShade, dx: 10, dy: 0)
            c.box(0, 50, 9, 6, 3, metalShade); c.box(87, 50, 9, 6, 3, metalShade)
            c.oval(48, 47, 44, 17, metalShade); c.oval(48, 46, 44, 17, 0xdfe6ea)
            // Red oil on one side, clear broth on the other.
            c.oval(48, 46.5, 39.5, 13.5, broth)
            c.shape("M48 33Q8.5 33 8.5 46.5Q8.5 60 48 60Q60 54 48 46.5Q36 39 48 33Z", chilli)
            c.line("M48 33Q36 39 48 46.5Q60 54 48 60", 0xdfe6ea, 3)
            for (x, y, t) in [(20, 44, 30), (30, 52, -25), (32, 40, 60)] as [(CGFloat, CGFloat, Double)] { c.about(x, y, turn: t).box(x - 5, y - 1.6, 10, 3.4, 1.7, chilliShade) }
            c.dot(24, 50, 1.6, 0x6d1510); c.dot(36, 47, 1.6, 0x6d1510); c.dot(16, 48, 1.6, 0x6d1510)
            ball(62, 41, 4.6, 0xf3cfa8, 0xd8a878); ball(72, 45, 4.6, 0xf3cfa8, 0xd8a878)
            c.oval(68, 53, 6, 2.6, Self.leaf); c.oval(77, 50, 4, 2, Self.leafShade)
            c.line("M30 26Q25 21 30 16Q35 11 30 6M48 26Q43 21 48 16Q53 11 48 6M66 26Q61 21 66 16Q71 11 66 6", 0xc8d6dc, 3)

        case .dimSum:
            let cane: UInt32 = 0xe3b670, caneShade: UInt32 = 0xb98743, dough: UInt32 = 0xfdf6e8, doughShade: UInt32 = 0xe2d5bc
            for y in [69, 52] as [CGFloat] {
                solid("M8 \(y)H88V\(y + 15)Q88 \(y + 19) 82 \(y + 19)H14Q8 \(y + 19) 8 \(y + 15)Z", cane, caneShade, dx: 10, dy: 0)
                c.line("M9 \(y + 13)H87", caneShade, 2)
                c.line("M20 \(y + 3)V\(y + 12)M34 \(y + 3)V\(y + 12)M48 \(y + 3)V\(y + 12)M62 \(y + 3)V\(y + 12)M76 \(y + 3)V\(y + 12)", caneShade, 1.6)
            }
            c.oval(48, 52, 40, 12, caneShade); c.oval(48, 51, 40, 12, cane); c.oval(48, 51.5, 34, 9, 0x9a6c33)
            // Prawn dumplings, a pork siu mai and a bun.
            solid("M16 53Q14 40 29 38Q43 40 42 53Q29 58 16 53Z", 0xfbe3d8, 0xe5b7a4); c.line("M22 44L24 50M29 41V50M36 44L34 50", 0xe5a48d, 1.8)
            solid("M55 53Q53 38 68 36Q82 38 81 53Q68 58 55 53Z", dough, doughShade); c.line("M68 38Q64 42 60 42M68 38Q68 44 67 46M68 38Q72 42 77 43", doughShade, 1.8)
            solid("M37 57L39 45Q48 41 57 45L59 57Q48 62 37 57Z", 0xf5cf63, 0xd4a336); c.oval(48, 45, 9, 3.6, 0xd98a5f); c.dot(48, 44, 2.6, 0xf0742e)
            c.line("M28 28Q24 23 28 18Q32 13 28 8M48 28Q44 23 48 18Q52 13 48 8M68 28Q64 23 68 18Q72 13 68 8", 0xc8d6dc, 3)

        case .beefNoodles:
            let broth: UInt32 = 0xd98a3a, noodle: UInt32 = 0xffe6a3
            c.line("M56 40L88 6M62 42L95 12", 0x9c5b33, 3)
            solid("M5 48H91Q88 74 66 82H30Q8 74 5 48Z", china, chinaShade, dx: 11, dy: 0)
            c.box(32, 80, 32, 7, 2, chinaShade)
            c.line("M12 60Q20 66 28 61Q36 66 44 61Q52 66 60 61Q68 66 76 61Q80 63 84 60", blue, 2.4)
            c.oval(48, 47, 43, 14, chinaShade); c.oval(48, 46, 43, 14, china); c.oval(48, 47, 38, 11, broth)
            c.line("M18 48Q30 40 42 48Q54 56 70 48M20 52Q34 46 48 53Q60 57 72 52M24 44Q36 38 50 44Q62 50 76 45", noodle, 2.8)
            solid("M22 41Q32 34 42 40L40 47Q30 48 22 46Z", 0xa8583a, 0x7c3b25, dx: 3); solid("M28 47Q38 42 46 47L43 53Q33 54 28 51Z", 0xb8664a, 0x8a4530, dx: 3)
            c.oval(62, 42, 9, 4, 0xfaf6ea); c.oval(62, 42, 5.5, 2.2, 0xe6dfcc)
            for (x, y) in [(52, 40), (57, 50), (66, 50), (72, 44), (50, 55), (76, 50)] as [(CGFloat, CGFloat)] { c.dot(x, y, 2, Self.leaf) }
            c.shape("M66 53Q72 50 78 52Q74 57 66 56Z", Self.red); c.dot(47, 40, 2.2, Self.red)
            c.line("M30 28Q26 23 30 18Q34 13 30 8M44 26Q40 21 44 16", 0xc8d6dc, 3)

        case .porcelain:
            c.oval(48, 86, 22, 3.5, 0xa88a5c)
            solid("M40 12H56V24Q58 31 70 38Q80 48 74 62Q66 74 62 85H34Q30 74 22 62Q16 48 26 38Q38 31 40 24Z", china, chinaShade, dx: 9, dy: 0)
            solid("M37 7H59Q61 10 58 14H38Q35 10 37 7Z", china, chinaShade, dx: 5, dy: 0)
            c.line("M39 14.5H57M40 25Q48 27.5 56 25M35 82.5H61", blue, 2.4)
            c.line("M28 38Q48 45 68 38M27 68Q48 75 69 68", blue, 2.4)
            // A peony with its leaves; plantain leaves round the neck and foot.
            for t in stride(from: 0.0, to: 360, by: 60) { c.about(48, 56, turn: t).oval(48, 50.5, 3.6, 4.6, blue) }
            c.dot(48, 56, 2.8, china)
            c.line("M39 57Q32 60 27 54M57 57Q64 60 69 54", blue, 2)
            c.shape("M27 54Q26 47 33 47Q34 53 27 54Z", blue); c.shape("M69 54Q70 47 63 47Q62 53 69 54Z", blue); c.shape("M32 58Q32 64 38 64Q38 59 32 58Z", blue); c.shape("M64 58Q64 64 58 64Q58 59 64 58Z", blue)
            c.line("M43 18L45 22L47 18M49 18L51 22L53 18M37 80L40 74L43 80M45 80L48 74L51 80M53 80L56 74L59 80", blue, 1.6)

        case .yurt:
            let felt: UInt32 = 0xf6f1e4, feltShade: UInt32 = 0xd8cfb9, band: UInt32 = 0x3f7fc4
            solid("M1 86Q24 76 48 80Q74 76 95 86Q80 90 48 90Q14 90 1 86Z", 0x9ccb5d, 0x78a843, dx: 3, dy: 2)
            solid("M12 50H84V80Q84 84 48 84Q12 84 12 80Z", felt, feltShade, dx: 12, dy: 0)
            solid("M8 52Q14 32 38 22H58Q82 32 88 52Q48 58 8 52Z", felt, feltShade, dx: 12)
            c.line("M40 24Q26 36 22 53M48 23V55M56 24Q70 36 74 53", feltShade, 2)
            c.line("M9 52.5Q48 58.5 87 52.5", band, 4); c.line("M12 72Q48 77 84 72", band, 2.6)
            c.line("M16 53Q20 57 24 54Q28 58 32 55.4M64 55.4Q68 58 72 54Q76 57 80 53", Self.gold, 1.6)
            c.box(38, 17, 20, 7, 3, 0xc9583f); c.line("M48 17V24M43 18V23M53 18V23", 0x8f3626, 1.6)
            c.box(37, 57, 22, 28, 2, 0x9d3f2d); c.box(39.5, 59.5, 17, 25, 1, 0xd8653f); c.line("M48 60V84", 0x9d3f2d, 1.8)
            c.line("M42 66L45 70L42 74M54 66L51 70L54 74", Self.gold, 2)
            c.line("M67 26V12", 0x6f7c87, 4); c.line("M67 8Q63 5 67 1", 0xc8d6dc, 3)

        case .goldenMonkey:
            let fur: UInt32 = 0xf2a23c, furShade: UInt32 = 0xcb7722, pale: UInt32 = 0xfbd9a0, face: UInt32 = 0x8fc3e0, faceShade: UInt32 = 0x6aa3c6
            c.line("M70 78Q92 78 90 58Q88 46 80 50", furShade, 7); c.line("M69.5 77Q90.5 77 88.8 58Q87 47.5 80.5 50.5", fur, 4.4)
            solid("M22 82Q20 52 36 46H60Q76 52 74 82Q72 88 48 88Q24 88 22 82Z", fur, furShade, dx: 8)
            solid("M36 56Q48 50 60 56Q64 76 48 84Q32 76 36 56Z", pale, 0xe9bd7c, dx: 4)
            solid("M22 34Q18 10 48 7Q78 10 74 34Q74 54 48 56Q22 54 22 34Z", fur, furShade, dx: 7)
            c.shape("M30 13Q38 5 48 4Q58 5 66 13Q58 17 48 16Q38 17 30 13Z", 0x9c5520)
            c.shape("M31 34Q29 21 39 21Q45 21 48 25Q51 21 57 21Q67 21 65 34Q64 48 48 50Q32 48 31 34Z", faceShade)
            c.shape("M31.5 33Q30 21.5 39 21.5Q45 21.5 48 25.5Q51 21.5 57 21.5Q64 21.5 63 33Q61 46 48 48Q34 46 31.5 33Z", face)
            c.dot(40, 31, 3.4, 0x2d2a2e); c.dot(56, 31, 3.4, 0x2d2a2e); c.dot(41.2, 29.8, 1.1, 0xffffff); c.dot(57.2, 29.8, 1.1, 0xffffff)
            // Nostrils that face forward, and pale lips.
            c.dot(46, 36, 1.3, 0x3d5b70); c.dot(50, 36, 1.3, 0x3d5b70); c.oval(48, 43, 7, 3.6, 0xf3dccb); c.line("M44.5 43Q48 45 51.5 43", 0x8a5a4a, 1.4)
            solid("M22 60Q18 74 28 82L36 80L31 66Z", fur, furShade, dx: 3); solid("M74 60Q78 74 68 82L60 80L65 66Z", fur, furShade, dx: 3)
            c.oval(33, 84.5, 8, 4, 0x6b4a35); c.oval(63, 84.5, 8, 4, 0x6b4a35)

        case .redCrownedCrane:
            let plume: UInt32 = 0xfbfaf6, plumeShade: UInt32 = 0xd3d8da, black: UInt32 = 0x39414c
            solid("M8 88Q28 80 50 84Q74 80 90 88Z", 0x9ccb5d, 0x78a843, dx: 3, dy: 2)
            c.line("M14 86V66M20 86V58M82 86V62M88 86V70", Self.leafShade, 2); c.oval(20, 58, 2, 5, Self.bark); c.oval(82, 62, 2, 5, Self.bark)
            c.line("M46 64V85M54 64L56 74L53 85M46 85H40M53 85H47", black, 2.6)
            c.line("M36 50Q26 42 30 30Q35 20 32 15", plumeShade, 8.4); c.line("M35.2 49.4Q25.4 42 29.4 30Q34.4 20 31.4 15", plume, 6)
            c.line("M34 44Q26.5 39 30 29Q33 22 33 16", black, 5)
            solid("M28 46Q40 38 60 44Q80 48 84 58Q66 70 46 67Q30 64 28 46Z", plume, plumeShade, dx: 5, dy: 3)
            c.shape("M66 52Q86 50 92 66Q88 74 80 72Q84 66 76 68Q78 62 68 63Q72 58 62 58Z", black)
            c.line("M44 52Q54 58 66 56M40 58Q50 63 60 62", plumeShade, 1.8)
            ball(31, 13, 6, plume, plumeShade); c.shape("M25.5 11Q26 4.5 32 5Q37 6 37 11Q31 8.5 25.5 11Z", Self.red)
            c.shape("M26 11L8 15.5L26 16.5Z", 0x7e8a78); c.dot(29, 13, 1.4, black)

        default: break
        }
    }
}
