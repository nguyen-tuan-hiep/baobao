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

    /// One big landmark in the middle of a 100-point square, over a pale sun: it is mostly seen at the size of a thumbnail.
    func draw(_ c: GraphicsContext) {
        /// A swept roof centred on x: its eaves at y, `w` wide, `h` tall, with round curled tips on a darker lower edge.
        func roof(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, _ edge: UInt32, ridge: CGFloat = 0.14) {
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
        }
        func arch(_ x: CGFloat, _ foot: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32) {
            c.shape("M\(x - w / 2) \(foot)V\(foot - h + w / 2)Q\(x - w / 2) \(foot - h) \(x) \(foot - h)Q\(x + w / 2) \(foot - h) \(x + w / 2) \(foot - h + w / 2)V\(foot)Z", hex)
        }
        func tree(_ x: CGFloat, _ y: CGFloat, _ k: CGFloat, _ hex: UInt32 = 0x58a700) { c.dot(x - 8 * k, y, 7 * k, hex); c.dot(x, y - 5 * k, 9 * k, hex); c.dot(x + 8 * k, y, 7 * k, hex) }

        switch self {
        case .temple:
            // The Temple of Heaven.
            c.dot(50, 46, 39, 0x7ff0d2)
            c.oval(50, 106, 86, 26, 0x58cc02); tree(6, 82, 1, 0xff9cc8); tree(94, 82, 1, 0xff9cc8)
            c.box(10, 84, 80, 10, 4, 0xe3cdbb); c.box(10, 82, 80, 9, 4, 0xffffff); c.box(20, 75, 60, 9, 3, 0xe3cdbb); c.box(20, 73, 60, 8, 3, 0xffffff)
            c.box(27, 56, 46, 17, 2, 0xff4b4b); for x in [30, 39.5, 56.5, 66] as [CGFloat] { c.box(x, 56, 4, 17, 1, 0xffc800) }
            arch(50, 73, 11, 13, 0x8f1d18)
            roof(50, 58, 76, 17, 0x2b70c9, 0x1f4f94); c.box(35, 37, 30, 6, 1, 0xffc800)
            roof(50, 40, 56, 16, 0x2b70c9, 0x1f4f94); c.box(41, 20, 18, 6, 1, 0xffc800)
            roof(50, 23, 37, 14, 0x2b70c9, 0x1f4f94, ridge: 0.05); c.dot(50, 7.5, 4.5, 0xffd900)
        case .wall:
            // A watchtower on the Great Wall.
            c.dot(80, 20, 11, 0xffd900)
            c.oval(16, 96, 52, 46, 0x89e219); c.oval(88, 100, 46, 44, 0x89e219)
            for run in ["Q24 70 -8 90", "Q78 66 108 84"] {
                c.line("M50 72\(run)", 0xb9813e, 25)
                var top = c; top.translateBy(x: 0, y: -13)
                top.stroke(SVGPath.parse("M50 68\(run)"), with: .color(Color(hex: 0xffd9a0)), style: StrokeStyle(lineWidth: 9, dash: [8, 5]))
                c.line("M50 68\(run)", 0xf3c078, 22)
            }
            c.box(29, 27, 42, 56, 3, 0xb9813e); c.box(29, 27, 42, 53, 3, 0xffd089)
            for x in [25, 38.7, 52.3, 66] as [CGFloat] { c.box(x, 16, 9, 14, 2, 0xffd089) }
            c.box(25, 25, 50, 9, 2.5, 0xb9813e); c.box(25, 25, 50, 6.5, 2.5, 0xffe2b5)
            c.box(36, 42, 8, 11, 4, 0x7a4a1e); c.box(56, 42, 8, 11, 4, 0x7a4a1e); arch(50, 80, 14, 21, 0x7a4a1e)
            c.line("M50 24V5", 0x7a4a1e, 2.5); c.shape("M50 3L69 8.5L50 14Z", 0xff4b4b)
            c.oval(50, 106, 80, 25, 0x58cc02); tree(12, 92, 1); tree(90, 94, 0.9)
        case .garden:
            // A garden's moon gate, with a pavilion beyond.
            c.box(-2, 28, 104, 74, 0, 0xdcf1ff); c.box(-2, 88, 104, 14, 0, 0x58cc02)
            for i in 0..<11 { c.dot(CGFloat(i) * 10, 31, 5.5, 0x1261a8) }
            c.box(-2, 17, 104, 13, 0, 0x1c86dd); c.box(-2, 13, 104, 6, 3, 0x1261a8)
            c.dot(50, 64, 31, 0xffffff); c.dot(50, 64, 26, 0x9fe0ff)
            var view = c; view.clip(to: Path(ellipseIn: CGRect(x: 24, y: 38, width: 52, height: 52)))
            view.dot(64, 48, 5, 0xffd900); view.oval(50, 92, 38, 16, 0x58cc02); view.shape("M44 92L47 78H53L56 92Z", 0xffe9c9)
            c.box(38, 63, 4, 15, 1, 0xea2b2b); c.box(58, 63, 4, 15, 1, 0xea2b2b); roof(50, 64, 34, 14, 0xff9600, 0xe07b00); c.dot(50, 48.5, 2.6, 0xffd900)
            c.line("M9 100V40M18 100V52", 0x58a700, 4); c.line("M9 58L18 50M9 74L1 66M18 68L26 61", 0x58cc02, 5)
            c.line("M88 34V42", 0x1261a8, 2); c.oval(88, 51, 8.5, 9, 0xff4b4b); c.box(83, 41, 10, 3.5, 1.5, 0xffc800); c.box(83, 58, 10, 3.5, 1.5, 0xffc800); c.line("M88 62V70", 0xffc800, 2.5)
        case .palace:
            // The Potala Palace under snow peaks.
            c.shape("M-12 88L20 24L44 62L66 12L114 88Z", 0x5f78dc); c.shape("M20 24L32 43L25 40L19 47L10 44Z", 0xffffff); c.shape("M66 12L81 36L73 33L65 41L54 38Z", 0xffffff)
            c.oval(50, 104, 84, 30, 0x58cc02)
            c.shape("M8 89L17 58H83L92 89Z", 0xd3c3d6); c.shape("M8 86L17 57H83L92 86Z", 0xffffff); c.box(15, 55, 70, 5, 2, 0xea2b2b)
            c.shape("M33 86L37 37H63L67 86Z", 0xb3261e); c.shape("M33 83L37 37H63L67 83Z", 0xff4b4b)
            for y in [48, 59, 70] as [CGFloat] { for x in [42, 50, 58] as [CGFloat] { c.box(x - 2.2, y, 4.4, 6, 1, 0xffe2b8) } }
            for x in [21, 28.5, 71.5, 79] as [CGFloat] { c.box(x - 2.2, 66, 4.4, 6, 1, 0x5b3a29); c.box(x - 2.2, 76, 4.4, 6, 1, 0x5b3a29) }
            roof(50, 38, 40, 14, 0xffc800, 0xe09c00); c.dot(50, 22, 3, 0xffd900)
            c.oval(50, 110, 80, 24, 0x89e219); tree(8, 92, 0.9); tree(92, 92, 0.9)
        case .pillars:
            // The stone pillars of Zhangjiajie.
            c.dot(24, 22, 11, 0xffd900)
            for (x, y, w) in [(7, 52, 20), (74, 44, 20), (35, 28, 30)] as [(CGFloat, CGFloat, CGFloat)] {
                c.box(x, y, w, 80, 8, 0xb07a4a); c.box(x, y, w * 0.68, 80, 8, 0xeab98a)
                c.line("M\(x + w * 0.16) \(y + 22)H\(x + w * 0.44)M\(x + w * 0.3) \(y + 36)H\(x + w * 0.56)", 0xb07a4a, 2.5)
                c.oval(x + w / 2, y + 2, w * 0.58, 6.5, 0x58a700); c.oval(x + w / 2, y, w * 0.58, 5.5, 0x58cc02); c.oval(x + w * 0.86, y + 30, w * 0.24, 4, 0x58cc02)
            }
            tree(38, 25, 0.6); c.box(45, 16, 14, 12, 1, 0xff4b4b); arch(52, 28, 5, 7, 0x7a1c18); roof(52, 17, 28, 10, 0xff9600, 0xe07b00)
            var mist = c; mist.opacity = 0.85; mist.line("M8 78H24M30 68H46M58 78H90", 0xffffff, 8)
            c.oval(50, 106, 84, 22, 0x58cc02); tree(14, 94, 1); tree(86, 94, 1)
        case .river:
            // The Li River's hills, and a raft.
            c.dot(80, 20, 11, 0xffd900)
            c.shape("M-12 74Q2 26 16 34Q32 44 38 74Z", 0x57c9b0); c.shape("M62 74Q72 32 86 40Q102 48 110 74Z", 0x57c9b0)
            c.shape("M22 74Q32 8 50 12Q70 16 80 74Z", 0x2a9d86); c.shape("M22 74Q32 8 50 12Q40 34 44 74Z", 0x46bfa4)
            c.box(-2, 70, 104, 34, 0, 0x1899d6); c.box(-2, 73, 104, 31, 0, 0x1cb0f6); c.line("M-2 71H102", 0x89e219, 5)
            c.line("M8 82H22M78 80H92M66 95H84M12 95H24", 0xbfe9ff, 3)
            c.line("M26 88Q50 95 74 88", 0x8a5a24, 6); c.line("M26 86Q50 93 74 86", 0xe3ad62, 4.5)
            c.line("M64 60L58 92", 0x8a5a24, 2.5); c.shape("M41 88L44 70H54L57 88Z", 0xff4b4b); c.line("M52 74L61 72", 0xff4b4b, 4.5)
            c.dot(49, 65, 5, 0xffd9b8); c.shape("M37 64Q49 50 61 64Q49 68 37 64Z", 0xffc800)
        case .dunes:
            // The singing sands of Dunhuang: a tower by the crescent lake, and a camel.
            c.dot(66, 36, 25, 0xffa1a6); c.dot(66, 36, 18, 0xffd900)
            c.shape("M-6 76L30 40Q52 66 108 60V104H-6Z", 0xffb340); c.shape("M30 40Q34 60 18 78L-6 84V76Z", 0xffd27a)
            for (y, w) in [(70, 26), (57, 21), (44, 16)] as [(CGFloat, CGFloat)] { c.box(29 - w / 2, y - 2, w, 13, 1, 0xfff0d6); arch(29, y + 11, 5, 8, 0x7a1c18); roof(29, y, w + 14, 9, 0x2a9d86, 0x1c7563) }
            c.line("M29 34V29", 0xffd900, 3)
            c.oval(50, 104, 82, 27, 0xe89a2b); c.oval(44, 108, 82, 27, 0xffc65c)
            c.shape("M8 90Q34 80 62 90Q36 102 8 90Z", 0x1899d6); c.shape("M13 90Q35 84 57 90Q36 96 13 90Z", 0x5fd0ff)
            c.line("M70 78V90M74 78V90M85 78V90M89 78V90", 0x9c5a1f, 3); c.shape("M67 79Q66 69 71 67Q73 60 77 67Q80 69 82 67Q85 60 88 67Q93 69 92 79Z", 0xc47a30)
            c.line("M69 74Q62 74 62 63", 0xc47a30, 4.5); c.line("M62 62H57", 0xc47a30, 5); c.box(75, 66, 9, 10, 2, 0xff4b4b)
        case .pearl:
            // Shanghai's Oriental Pearl by the river.
            c.dot(50, 46, 39, 0xffcdb8)
            c.box(4, 50, 17, 40, 3, 0x7a52bd); c.box(4, 50, 11, 40, 3, 0x9a72dd)
            c.shape("M76 90V30Q78 22 94 18V90Z", 0x1899d6); c.shape("M76 90V30Q78 22 87 20V90Z", 0x5fd0ff)
            for y in [58, 67, 76] as [CGFloat] { c.line("M8 \(y)H16", 0xffe27a, 3) }
            for y in [38, 49, 60, 71] as [CGFloat] { c.line("M80 \(y)H90", 0xffffff, 2.5) }
            c.line("M50 20V5", 0xd9559f, 3); c.line("M50 84L34 92M50 84L66 92", 0xb9c6cf, 5)
            for x in [44, 50, 56] as [CGFloat] { c.line("M\(x) 24V90", 0xffffff, 3.5) }; c.line("M57.5 24V90", 0xd5dee4, 2)
            c.dot(50, 22, 6, 0xd9559f); c.dot(49, 21, 5, 0xff86d0)
            c.dot(50, 40, 11, 0xd9559f); c.dot(48.6, 38.6, 9.4, 0xff86d0); c.dot(50, 69, 15.5, 0xd9559f); c.dot(48, 67, 13.2, 0xff86d0)
            c.line("M41 41H59M37 70H63", 0xffffff, 2.5); c.dot(45, 35, 2.2, 0xffffff); c.dot(42, 62, 3, 0xffffff)
            c.box(-2, 88, 104, 16, 0, 0x1cb0f6); c.box(-2, 86, 104, 5, 0, 0x58cc02); c.line("M8 96H24M70 96H90", 0xbfe9ff, 3)
        case .gate:
            // The Gate of Heavenly Peace.
            c.dot(50, 44, 38, 0xffe3ad)
            c.box(-2, 80, 104, 24, 0, 0x58cc02); c.box(5, 58, 90, 32, 3, 0xb3261e); c.box(5, 58, 90, 28, 3, 0xff4b4b)
            arch(50, 88, 17, 22, 0x7a1c18); arch(25, 88, 10, 15, 0x7a1c18); arch(75, 88, 10, 15, 0x7a1c18)
            c.box(1, 86, 98, 8, 2, 0xd9c3b0); c.box(1, 86, 98, 5.5, 2, 0xffffff)
            roof(50, 58, 94, 15, 0xffc800, 0xe09c00); c.box(22, 36, 56, 9, 1, 0xea2b2b); for x in [27, 38, 50, 62, 73] as [CGFloat] { c.box(x - 2, 36, 4, 9, 1, 0x2a9d86) }
            roof(50, 38, 74, 19, 0xffc800, 0xe09c00, ridge: 0.22); c.dot(33, 18, 3, 0xe09c00); c.dot(67, 18, 3, 0xe09c00)
            c.shape("M39 102L43 86H57L61 102Z", 0xffffff); c.line("M41 96H59", 0xd9c3b0, 1.8)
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
            c.fill(Path(CGRect(origin: .zero, size: area)), with: .color(Color(hex: scene.sky)))
            c.scaleBy(x: area.width / 100, y: area.height / 100)
            scene.draw(c)
        }
        .frame(width: size, height: size)
        .clipShape(.rect(cornerRadius: size * 0.27, style: .continuous))
        .accessibilityHidden(true)
    }
}
