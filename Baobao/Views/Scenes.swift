import SwiftUI

/// Each level's landmark.
enum Landscape: String {
    case temple, wall, garden, palace, pillars, river, dunes, pearl, gate

    /// A book's scene ("4A").
    static func level(_ book: String) -> Landscape {
        ["1": .temple, "2": .wall, "3": .garden, "4A": .palace, "4B": .pillars, "5A": .river, "5B": .dunes, "6A": .pearl, "6B": .gate][book] ?? .temple
    }

    /// The level's colour: one even run from teal round to amber, so the nine books read as a set. In OKLCH all have about the
    /// same lightness (0.73) and strength, 31° of hue apart. The run leaves out green: that means done.
    var sky: UInt32 {
        switch self {
        case .temple: 0x03c3a8
        case .wall: 0x08bdd2
        case .garden: 0x29b2ff
        case .palace: 0x88a1ff
        case .pillars: 0xbc8bff
        case .river: 0xe877d7
        case .dunes: 0xff719b
        case .pearl: 0xff7b5a
        case .gate: 0xf7981a
        }
    }

    /// `a` moved toward `b` by t (0...1), channel by channel.
    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double) -> UInt32 {
        [16, 8, 0].reduce(UInt32(0)) { out, s in
            let v = Double((a >> UInt32(s)) & 0xff) * (1 - t) + Double((b >> UInt32(s)) & 0xff) * t
            return out | UInt32(v.rounded()) << UInt32(s)
        }
    }

    /// One big landmark in the middle of a 100-point square: it is mostly seen at the size of a thumbnail, so the
    /// details stay chunky. Far things fade into the level's sky.
    func draw(_ c: GraphicsContext) {
        let haze = Landscape.mix(sky, 0xffffff, 0.38), ink = Landscape.mix(sky, 0x1f2a44, 0.65)
        /// A swept roof centred on x: its eaves at y, `w` wide, `h` tall, with round curled tips on a darker lower edge
        /// and a lit line along the eave.
        func roof(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, _ edge: UInt32, ridge: CGFloat = 0.14, lit: UInt32? = nil) {
            for (dy, color) in [(CGFloat(3), edge), (0, hex)] {
                let p = Path { p in
                    p.move(to: CGPoint(x: x - w / 2, y: y - 5 + dy))
                    p.addQuadCurve(to: CGPoint(x: x - w * ridge, y: y - h + dy), control: CGPoint(x: x - w * 0.22, y: y - h * 0.3 + dy))
                    p.addLine(to: CGPoint(x: x + w * ridge, y: y - h + dy))
                    p.addQuadCurve(to: CGPoint(x: x + w / 2, y: y - 5 + dy), control: CGPoint(x: x + w * 0.22, y: y - h * 0.3 + dy))
                    p.addQuadCurve(to: CGPoint(x: x - w / 2, y: y - 5 + dy), control: CGPoint(x: x, y: y + 4 + dy)); p.closeSubpath()
                }
                c.fill(p, with: .color(Color(hex: color)))
                c.stroke(p, with: .color(Color(hex: color)), style: StrokeStyle(lineWidth: 3, lineJoin: .round))
            }
            if let lit { c.line("M\(x - w / 2 + 5) \(y - 7)Q\(x) \(y - 1) \(x + w / 2 - 5) \(y - 7)", lit, 1.6) }
        }
        func arch(_ x: CGFloat, _ foot: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32) {
            c.shape("M\(x - w / 2) \(foot)V\(foot - h + w / 2)Q\(x - w / 2) \(foot - h) \(x) \(foot - h)Q\(x + w / 2) \(foot - h) \(x + w / 2) \(foot - h + w / 2)V\(foot)Z", hex)
        }
        func tree(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ hex: UInt32 = 0x58a700, lit: UInt32 = 0x7ad11f) {
            c.line("M\(x) \(y + 2 * k)V\(y + 11 * k)", 0x8a5a24, 2.4 * k)
            c.dot(x - 8 * k, y, 7 * k, hex); c.dot(x, y - 5 * k, 9 * k, hex); c.dot(x + 8 * k, y, 7 * k, hex)
            c.dot(x - 2.5 * k, y - 8 * k, 4 * k, lit); c.dot(x - 9 * k, y - 2 * k, 2.6 * k, lit)
        }
        func cloud(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) {
            c.oval(x, y, 11 * k, 4.2 * k, 0xffffff); c.dot(x - 4 * k, y - 3 * k, 5 * k, 0xffffff); c.dot(x + 3 * k, y - 4.5 * k, 6 * k, 0xffffff)
        }
        func bird(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat = 1) {
            c.line("M\(x - 3.2 * k) \(y)Q\(x - 1.6 * k) \(y - 2.2 * k) \(x) \(y)Q\(x + 1.6 * k) \(y - 2.2 * k) \(x + 3.2 * k) \(y)", ink, 1.3)
        }
        func sun(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
            var glow = c; glow.opacity = 0.35; glow.dot(x, y, r + 5, 0xffffff)
            c.dot(x, y, r, 0xffd900); c.dot(x - r * 0.28, y - r * 0.28, r * 0.42, 0xffeb6b)
        }
        /// A string of prayer flags hung from `a` to `b`, sagging through `m`.
        func flags(_ a: CGPoint, _ m: CGPoint, _ b: CGPoint) {
            c.line("M\(a.x) \(a.y)Q\(m.x) \(m.y) \(b.x) \(b.y)", 0xffffff, 0.8)
            for (i, hex) in ([0x1cb0f6, 0xffffff, 0xff4b4b, 0x58cc02, 0xffc800] as [UInt32]).enumerated() {
                let t = 0.14 + CGFloat(i) * 0.18, u = 1 - t
                let x = u * u * a.x + 2 * u * t * m.x + t * t * b.x, y = u * u * a.y + 2 * u * t * m.y + t * t * b.y
                c.shape("M\(x - 1.8) \(y - 0.3)L\(x + 1.8) \(y + 0.3)L\(x) \(y + 4)Z", hex)
            }
        }

        switch self {
        case .temple:
            // The Temple of Heaven.
            c.dot(50, 46, 39, 0x7ff0d2); cloud(13, 26, 0.9); cloud(90, 16, 0.75); bird(80, 34); bird(86, 30, 0.75)
            c.oval(50, 106, 86, 26, 0x58cc02)
            tree(6, 82, 1, 0xff86c2, lit: 0xffc4e0); tree(94, 82, 1, 0xff86c2, lit: 0xffc4e0)
            c.box(10, 84, 80, 10, 4, 0xe3cdbb); c.box(10, 82, 80, 9, 4, 0xffffff)
            c.line("M13 79H87", 0xffffff, 1.4); for x in stride(from: CGFloat(13), through: 87, by: 4.6) { c.box(x - 0.8, 78.5, 1.6, 4, 0.6, 0xffffff) }
            c.box(20, 75, 60, 9, 3, 0xe3cdbb); c.box(20, 73, 60, 8, 3, 0xffffff)
            c.line("M22 70H78", 0xffffff, 1.4); for x in stride(from: CGFloat(22), through: 78, by: 4.6) { c.box(x - 0.8, 69.5, 1.6, 4, 0.6, 0xffffff) }
            c.box(43, 73, 14, 21, 1, 0xf3e7dc); for y in [76, 79, 82, 85, 88, 91] as [CGFloat] { c.line("M43.5 \(y)H56.5", 0xe3cdbb, 0.9) }
            c.box(27, 56, 46, 17, 2, 0xff4b4b); c.box(27, 69, 46, 4, 1, 0xd93636)
            for x in [33, 61] as [CGFloat] { c.box(x, 59, 6, 9, 1, 0xb3261e); c.line("M\(x + 3) 59.5V67.5M\(x + 0.5) 63.5H\(x + 5.5)", 0xffc800, 0.9) }
            for x in [30, 39.5, 56.5, 66] as [CGFloat] { c.box(x, 56, 4, 17, 1, 0xffc800) }
            arch(50, 73, 11, 13, 0x8f1d18); c.line("M50 63V73", 0xb3261e, 0.9)
            roof(50, 58, 76, 17, 0x2b70c9, 0x1f4f94, lit: 0x5c9cf0)
            c.box(35, 37, 30, 6, 1, 0xffc800); for x in stride(from: CGFloat(38), through: 62, by: 6) { c.dot(x, 40, 1.1, 0xff4b4b) }
            roof(50, 40, 56, 16, 0x2b70c9, 0x1f4f94, lit: 0x5c9cf0)
            c.box(41, 20, 18, 6, 1, 0xffc800); for x in [44, 50, 56] as [CGFloat] { c.dot(x, 23, 1.1, 0xff4b4b) }
            roof(50, 23, 37, 14, 0x2b70c9, 0x1f4f94, ridge: 0.05, lit: 0x5c9cf0)
            c.line("M50 12V7", 0xe0a800, 2); c.dot(50, 7, 4.5, 0xffd900); c.dot(48.6, 5.6, 1.6, 0xfff3a0)
        case .wall:
            // A watchtower on the Great Wall, which runs on over the far ridges.
            sun(80, 20, 11); cloud(16, 20, 0.9); bird(58, 14); bird(64, 10, 0.75)
            c.shape("M-6 74L14 46L28 58L46 36L62 58L80 42L108 74Z", haze)
            c.line("M14 46L28 58L46 36", Landscape.mix(haze, 0xb9813e, 0.35), 2.2); c.line("M62 58L80 42L100 56", Landscape.mix(haze, 0xb9813e, 0.35), 2.2)
            c.oval(16, 96, 52, 46, 0x89e219); c.oval(88, 100, 46, 44, 0x89e219)
            for run in ["Q24 70 -8 90", "Q78 66 108 84"] {
                c.line("M50 72\(run)", 0xb9813e, 25)
                var top = c; top.translateBy(x: 0, y: -13)
                top.stroke(SVGPath.parse("M50 68\(run)"), with: .color(Color(hex: 0xffd9a0)), style: StrokeStyle(lineWidth: 9, dash: [8, 5]))
                c.line("M50 68\(run)", 0xf3c078, 22)
                var bricks = c; bricks.stroke(SVGPath.parse("M50 72\(run)"), with: .color(Color(hex: 0xe0a860)), style: StrokeStyle(lineWidth: 1.2, dash: [3, 4]))
            }
            c.box(29, 27, 42, 56, 3, 0xb9813e); c.box(29, 27, 42, 53, 3, 0xffd089); c.box(62, 27, 9, 53, 3, 0xf3c27a)
            c.line("M33 62H40M46 68H54M58 61H66M34 74H42M57 73H63", 0xe9b367, 1.6)
            for x in [25, 38.7, 52.3, 66] as [CGFloat] { c.box(x, 16, 9, 14, 2, 0xffd089) }
            c.box(25, 25, 50, 9, 2.5, 0xb9813e); c.box(25, 25, 50, 6.5, 2.5, 0xffe2b5)
            arch(40, 53, 8, 12, 0x7a4a1e); arch(60, 53, 8, 12, 0x7a4a1e)
            arch(50, 80, 14, 21, 0x7a4a1e); c.line("M47 66V80M53 66V80", 0x5c3412, 1.1); c.dot(54.5, 73, 0.9, 0xffc800)
            c.line("M50 24V5", 0x7a4a1e, 2.5); c.dot(50, 4.5, 1.8, 0xffc800); c.shape("M51 4Q60 2 69 8.5Q60 12 51 13Z", 0xff4b4b); c.dot(58, 8.5, 1.6, 0xffd900)
            c.oval(50, 106, 80, 25, 0x58cc02); tree(12, 90, 1); tree(90, 92, 0.9)
            c.dot(30, 94, 1.5, 0xffffff); c.dot(36, 97, 1.5, 0xffc800); c.dot(68, 95, 1.5, 0xff86d0)
        case .garden:
            // A garden's moon gate, with a pavilion over a pond beyond.
            c.box(-2, 28, 104, 74, 0, 0xe9f6ff); c.box(-2, 36, 104, 3, 0, 0xc9e5f7); c.box(-2, 88, 104, 14, 0, 0x58cc02)
            c.box(-2, 17, 104, 13, 0, 0x1c86dd); for i in 0..<13 { c.line("M\(CGFloat(i) * 9 - 2) 18V28", 0x1574c4, 1.4) }
            c.box(-2, 13, 104, 6, 3, 0x1261a8)
            for i in 0..<11 { c.dot(CGFloat(i) * 10, 31, 5.5, 0x1261a8); c.dot(CGFloat(i) * 10, 31, 2.4, 0x3a9ae8) }
            c.dot(50, 64, 33, 0xbcd5e6); c.dot(50, 64, 31, 0xffffff); c.dot(50, 64, 26, 0x9fe0ff)
            var view = c; view.clip(to: Path(ellipseIn: CGRect(x: 24, y: 38, width: 52, height: 52)))
            view.dot(65, 48, 5, 0xffd900); view.oval(36, 46, 7, 2.6, 0xffffff); view.oval(30, 80, 16, 9, 0x8fdc5a)
            view.oval(50, 92, 38, 16, 0x58cc02); view.oval(50, 85, 19, 4.5, 0x5fd0ff)
            var shine = view; shine.opacity = 0.4; shine.box(38, 81, 4, 6, 1, 0xea2b2b); shine.box(58, 81, 4, 6, 1, 0xea2b2b)
            view.oval(37, 86, 2.6, 1.2, 0x58a700); view.dot(63, 85.5, 1.7, 0xff86d0)
            c.box(38, 63, 4, 15, 1, 0xea2b2b); c.box(58, 63, 4, 15, 1, 0xea2b2b); c.line("M38 73H62", 0xb3261e, 1.4)
            roof(50, 64, 34, 14, 0xff9600, 0xe07b00, lit: 0xffbe55); c.dot(50, 48.5, 2.6, 0xffd900)
            c.line("M9 100V40M18 100V52", 0x58a700, 4); c.line("M26 100V66", 0x7ad11f, 3)
            c.line("M7 60H11M7 80H11M16 70H20M16 88H20M24 82H28", 0x3f8a00, 1.4)
            c.line("M9 58L18 50M9 74L1 66M18 68L26 61M9 46L2 41M26 74L32 70", 0x58cc02, 4.5)
            c.line("M88 34V42", 0x1261a8, 2); c.oval(88, 51, 8.5, 9, 0xff4b4b)
            c.line("M84 43Q80 51 84 59M92 43Q96 51 92 59M88 42V60", 0xd93636, 1.2); c.dot(84.5, 47.5, 1.8, 0xff9a9a)
            c.box(83, 41, 10, 3.5, 1.5, 0xffc800); c.box(83, 58, 10, 3.5, 1.5, 0xffc800); c.line("M88 62V70", 0xffc800, 2.5)
            c.oval(50, 95, 6, 2, 0xd6e3ec); c.oval(42, 99, 5, 1.7, 0xd6e3ec); c.oval(58, 99.5, 5, 1.7, 0xd6e3ec)
            c.dot(32, 93, 1.6, 0xff86d0); c.dot(72, 92, 1.6, 0xffc800); c.dot(80, 96, 1.6, 0xffffff)
        case .palace:
            // The Potala Palace under snow peaks, with prayer flags.
            c.shape("M-10 74L6 48L20 60L38 34L52 56L76 30L110 74Z", haze); cloud(88, 22, 0.8)
            c.shape("M-12 88L20 24L44 62L66 12L114 88Z", 0x5f78dc); c.shape("M20 24L44 62H34Z", 0x4e66c8); c.shape("M66 12L114 88H92Z", 0x4e66c8)
            c.shape("M20 24L32 43L25 40L19 47L10 44Z", 0xffffff); c.shape("M66 12L81 36L73 33L65 41L54 38Z", 0xffffff)
            flags(CGPoint(x: -2, y: 46), CGPoint(x: 10, y: 54), CGPoint(x: 24, y: 44)); flags(CGPoint(x: 74, y: 40), CGPoint(x: 88, y: 50), CGPoint(x: 102, y: 44))
            c.oval(50, 104, 84, 30, 0x58cc02)
            c.shape("M8 89L17 58H83L92 89Z", 0xd3c3d6); c.shape("M8 86L17 57H83L92 86Z", 0xffffff); c.box(15, 55, 70, 5, 2, 0xea2b2b)
            c.line("M10 85L33 72M90 85L67 72", 0xe6dbe8, 2)
            c.shape("M33 86L37 37H63L67 86Z", 0xb3261e); c.shape("M33 83L37 37H63L67 83Z", 0xff4b4b); c.box(36, 42, 28, 2.5, 1, 0xffc800)
            for y in [48, 59, 70] as [CGFloat] { for x in [42, 50, 58] as [CGFloat] { c.box(x - 2.2, y, 4.4, 6, 1, 0xffe2b8); c.box(x - 2.2, y, 4.4, 1.6, 0.6, 0xffc800) } }
            for x in [21, 28.5, 71.5, 79] as [CGFloat] { c.box(x - 2.2, 66, 4.4, 6, 1, 0x5b3a29); c.box(x - 2.2, 76, 4.4, 6, 1, 0x5b3a29) }
            roof(50, 38, 40, 14, 0xffc800, 0xe09c00, lit: 0xffe27a); c.line("M50 26V21", 0xe09c00, 1.6); c.dot(50, 20.5, 3, 0xffd900)
            c.oval(50, 110, 80, 24, 0x89e219); tree(8, 92, 0.9); tree(92, 92, 0.9)
            c.dot(30, 96, 1.5, 0xffffff); c.dot(70, 97, 1.5, 0xff86d0)
        case .pillars:
            // The stone pillars of Zhangjiajie, rising out of the mist.
            sun(24, 22, 11); bird(70, 18); bird(77, 23, 0.75)
            for (x, y, w) in [(20, 42, 11), (60, 36, 12), (90, 50, 10)] as [(CGFloat, CGFloat, CGFloat)] {
                c.box(x, y, w, 70, 4, haze)
            }
            for (x, y, w) in [(7, 52, 20), (74, 44, 20), (35, 28, 30)] as [(CGFloat, CGFloat, CGFloat)] {
                c.box(x, y, w, 80, 8, 0xb07a4a); c.box(x, y, w * 0.68, 80, 8, 0xeab98a); c.box(x + 2, y + 6, w * 0.14, 70, 2, 0xf6d1a8)
                c.line("M\(x + w * 0.16) \(y + 22)H\(x + w * 0.44)M\(x + w * 0.3) \(y + 36)H\(x + w * 0.56)M\(x + w * 0.2) \(y + 50)H\(x + w * 0.4)", 0xb07a4a, 2.2)
                c.oval(x + w / 2, y + 2, w * 0.58, 6.5, 0x58a700); c.oval(x + w / 2, y, w * 0.58, 5.5, 0x58cc02); c.oval(x + w * 0.86, y + 30, w * 0.24, 4, 0x58cc02)
                for px in [x + w * 0.18, x + w * 0.85] { c.shape("M\(px - 3) \(y + 1)L\(px) \(y - 7)L\(px + 3) \(y + 1)Z", 0x3f8a00) }
            }
            tree(38, 25, 0.6); c.box(45, 16, 14, 12, 1, 0xff4b4b); arch(52, 28, 5, 7, 0x7a1c18); roof(52, 17, 28, 10, 0xff9600, 0xe07b00, lit: 0xffbe55)
            var mist = c; mist.opacity = 0.85; mist.line("M8 78H24M30 68H46M58 78H90M40 88H60", 0xffffff, 8)
            c.oval(50, 106, 84, 22, 0x58cc02); tree(14, 94, 1); tree(86, 94, 1)
        case .river:
            // The Li River's hills, and a raft with a cormorant.
            sun(80, 20, 11); cloud(18, 18, 0.9); bird(56, 22); bird(62, 18, 0.75)
            c.shape("M46 74Q58 26 72 32Q86 40 92 74Z", haze)
            c.shape("M-12 74Q2 26 16 34Q32 44 38 74Z", 0x57c9b0); c.shape("M62 74Q72 32 86 40Q102 48 110 74Z", 0x57c9b0)
            c.shape("M22 74Q32 8 50 12Q70 16 80 74Z", 0x2a9d86); c.shape("M22 74Q32 8 50 12Q40 34 44 74Z", 0x46bfa4)
            c.box(-2, 70, 104, 34, 0, 0x1899d6); c.box(-2, 73, 104, 31, 0, 0x1cb0f6)
            var mirror = c; mirror.opacity = 0.3; mirror.shape("M24 73Q34 118 50 114Q68 110 78 73Z", 0x0e6f9e)
            c.line("M-2 71H102", 0x89e219, 5)
            c.line("M8 82H22M78 80H92M66 95H84M12 95H24", 0xbfe9ff, 3); c.line("M74 76H86", 0xfff3a0, 2.2)
            c.line("M26 88Q50 95 74 88", 0x8a5a24, 6); c.line("M26 86Q50 93 74 86", 0xe3ad62, 4.5)
            c.line("M64 60L58 92", 0x8a5a24, 2.5); c.shape("M41 88L44 70H54L57 88Z", 0xff4b4b); c.line("M52 74L61 72", 0xff4b4b, 4.5)
            c.dot(49, 65, 5, 0xffd9b8); c.shape("M37 64Q49 50 61 64Q49 68 37 64Z", 0xffc800); c.line("M40 63.5Q49 66 58 63.5", 0xe09c00, 1)
            c.oval(32, 83.5, 4, 2.6, 0x2b3237); c.dot(34.8, 80.2, 1.9, 0x2b3237); c.line("M36.4 80.2L39 80.8", 0xffc800, 1.2)
        case .dunes:
            // The singing sands of Dunhuang: a tower by the crescent lake, and a camel.
            c.dot(66, 36, 25, 0xffa1a6); sun(66, 36, 18); bird(40, 16); bird(46, 12, 0.75)
            c.shape("M-6 68Q30 50 62 60Q86 66 108 52V90H-6Z", haze)
            c.shape("M-6 76L30 40Q52 66 108 60V104H-6Z", 0xffb340); c.shape("M30 40Q34 60 18 78L-6 84V76Z", 0xffd27a)
            c.line("M48 68Q64 64 80 68M56 76Q72 72 92 76M88 64Q96 62 104 63", 0xe89a2b, 1.4)
            for (y, w) in [(70, 26), (57, 21), (44, 16)] as [(CGFloat, CGFloat)] {
                c.box(29 - w / 2, y - 2, w, 13, 1, 0xfff0d6); arch(29, y + 11, 5, 8, 0x7a1c18); roof(29, y, w + 14, 9, 0x2a9d86, 0x1c7563, lit: 0x46bfa4)
            }
            c.line("M29 34V29", 0xffd900, 3)
            c.oval(50, 104, 82, 27, 0xe89a2b); c.oval(44, 108, 82, 27, 0xffc65c)
            c.shape("M8 90Q34 80 62 90Q36 102 8 90Z", 0x1899d6); c.shape("M13 90Q35 84 57 90Q36 96 13 90Z", 0x5fd0ff); c.line("M24 90H34M40 91H46", 0xd9f4ff, 1.4)
            c.line("M9 89V82M11.5 90V79M14 89V83M58 89V83M60.5 90V81", 0x58a700, 1.3)
            c.line("M70 78V90M74 78V90M85 78V90M89 78V90", 0x9c5a1f, 3); c.shape("M67 79Q66 69 71 67Q73 60 77 67Q80 69 82 67Q85 60 88 67Q93 69 92 79Z", 0xc47a30)
            c.line("M69 74Q62 74 62 63", 0xc47a30, 4.5); c.line("M62 62H57", 0xc47a30, 5); c.dot(60, 61, 0.8, 0x4a2a0a)
            c.box(75, 66, 9, 10, 2, 0xff4b4b); c.line("M75.5 70H83.5", 0xffc800, 1.5); c.line("M92 72Q95 76 93 80", 0xc47a30, 1.6)
            c.oval(96, 97, 1.6, 0.9, 0xe89a2b); c.oval(99, 100, 1.6, 0.9, 0xe89a2b)
        case .pearl:
            // Shanghai's Oriental Pearl by the river, among the towers of Lujiazui.
            c.dot(50, 46, 39, 0xffcdb8); cloud(22, 22, 0.8)
            let back = Landscape.mix(sky, 0xb48ad6, 0.55)
            c.box(22, 62, 9, 28, 1, back); c.box(30, 70, 8, 20, 1, back)
            c.shape("M62 90V48H64V38H66V30H67.5V20H68.5V30H70V38H72V48H74V90Z", back)
            c.box(4, 50, 17, 40, 3, 0x7a52bd); c.box(4, 50, 11, 40, 3, 0x9a72dd)
            c.shape("M76 90V30Q78 22 94 18V90Z", 0x1899d6); c.shape("M76 90V30Q78 22 87 20V90Z", 0x5fd0ff); c.box(83, 23, 6, 4.5, 1.5, haze)
            for y in [58, 67, 76] as [CGFloat] { c.line("M8 \(y)H16", 0xffe27a, 3) }
            for y in [38, 49, 60, 71, 82] as [CGFloat] { c.line("M80 \(y)H90", 0xffffff, 2.2) }
            c.line("M50 20V5", 0xd9559f, 3); c.dot(50, 4.5, 1.5, 0xff86d0); c.line("M50 84L34 92M50 84L66 92", 0xb9c6cf, 5)
            for x in [44, 50, 56] as [CGFloat] { c.line("M\(x) 24V90", 0xffffff, 3.5) }; c.line("M57.5 24V90", 0xd5dee4, 2)
            c.dot(50, 22, 6, 0xd9559f); c.dot(49, 21, 5, 0xff86d0)
            c.dot(50, 40, 11, 0xd9559f); c.dot(48.6, 38.6, 9.4, 0xff86d0)
            for y in [53, 58] as [CGFloat] { c.dot(50, y, 2.6, 0xd9559f); c.dot(49.5, y - 0.5, 2, 0xff86d0) }
            c.dot(50, 69, 15.5, 0xd9559f); c.dot(48, 67, 13.2, 0xff86d0)
            c.line("M41 41H59M37 70H63", 0xffffff, 2.5); c.dot(45, 35, 2.2, 0xffffff); c.dot(42, 62, 3, 0xffffff)
            c.box(-2, 88, 104, 16, 0, 0x1cb0f6); c.box(-2, 86, 104, 5, 0, 0x58cc02)
            var mirror = c; mirror.opacity = 0.35; mirror.line("M50 92V104", 0xff86d0, 5); mirror.line("M85 92V100", 0x5fd0ff, 6)
            c.line("M8 96H24M70 99H82", 0xbfe9ff, 3)
            c.shape("M60 94H78L75 98.5H63Z", 0xffffff); c.box(65, 91, 7, 3.2, 1, 0xff4b4b)
        case .gate:
            // The Gate of Heavenly Peace, over the marble bridges.
            c.dot(50, 44, 38, 0xffe3ad); cloud(12, 18, 0.8); cloud(90, 12, 0.7)
            c.box(-2, 80, 104, 24, 0, 0x58cc02); c.box(5, 58, 90, 32, 3, 0xb3261e); c.box(5, 58, 90, 28, 3, 0xff4b4b)
            arch(50, 88, 17, 22, 0x7a1c18); arch(25, 88, 10, 15, 0x7a1c18); arch(75, 88, 10, 15, 0x7a1c18)
            for y in [73, 77, 81, 85] as [CGFloat] { for x in [46, 50, 54] as [CGFloat] { c.dot(x, y, 0.8, 0xffc800) } }
            c.box(1, 86, 98, 8, 2, 0xd9c3b0); c.box(1, 86, 98, 5.5, 2, 0xffffff)
            roof(50, 58, 94, 15, 0xffc800, 0xe09c00, lit: 0xffe27a)
            c.box(22, 36, 56, 9, 1, 0xea2b2b); for x in [27, 38, 50, 62, 73] as [CGFloat] { c.box(x - 2, 36, 4, 9, 1, 0x2a9d86) }
            for x in [32.5, 44, 56, 67.5] as [CGFloat] { c.line("M\(x) 45V48", 0xb3261e, 0.8); c.oval(x, 50.5, 2.6, 2.4, 0xff4b4b); c.box(x - 1.6, 47.6, 3.2, 1, 0.4, 0xffc800) }
            roof(50, 38, 74, 19, 0xffc800, 0xe09c00, ridge: 0.22, lit: 0xffe27a); c.dot(33, 18, 3, 0xe09c00); c.dot(67, 18, 3, 0xe09c00)
            c.box(-2, 95, 104, 9, 0, 0x1cb0f6); c.line("M8 100H18M82 100H92", 0xbfe9ff, 1.6)
            for x in [26, 50, 74] as [CGFloat] {
                c.shape("M\(x - 9) 100Q\(x) 90 \(x + 9) 100Z", 0xd9c3b0); c.shape("M\(x - 9) 98Q\(x) 89 \(x + 9) 98V100H\(x - 9)Z", 0xffffff)
                c.line("M\(x - 8) 96Q\(x) 88 \(x + 8) 96", 0xe8dccf, 1)
            }
        }
    }
}

/// A level's landmark as a small picture: the one colourful thing on its row or card.
struct Landmark: View {
    let scene: Landscape
    var size: CGFloat = 48
    var body: some View {
        Drawn.image("scene-\(scene.rawValue)", size: size) { c, area in
            var c = c
            let sky = Gradient(colors: [Color(hex: Landscape.mix(scene.sky, 0xffffff, 0.28)), Color(hex: scene.sky)])
            c.fill(Path(CGRect(origin: .zero, size: area)), with: .linearGradient(sky, startPoint: .zero, endPoint: CGPoint(x: 0, y: area.height * 0.7)))
            c.scaleBy(x: area.width / 100, y: area.height / 100)
            scene.draw(c)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.27, style: .continuous))
        .accessibilityHidden(true)
    }
}
