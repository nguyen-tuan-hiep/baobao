import SwiftUI

/// Huhu, the tiger (flat, 200-point box), after the cloth tigers made for children: a big square head with the character 王 on it,
/// rosette ears and a fanged muzzle, on a small standing body. Its tail is on the left, the side the poses' props leave free.
enum Huhu {
    private static let fur: UInt32 = 0xffa826, shade: UInt32 = 0xe87f1c, cream: UInt32 = 0xfff1d6, red: UInt32 = 0xe23b3b, ink: UInt32 = 0x2b1a1c, toe: UInt32 = 0xd9a878
    private static let head = "M100 50C124 50 150 54 156 78C160 94 160 108 154 120C148 134 126 138 100 138C74 138 52 134 46 120C40 108 40 94 44 78C50 54 76 50 100 50Z"
    private static let trunk = "M66 124C58 146 64 166 78 168H122C136 166 142 146 134 124Z"
    private static let tail = SVGPath.parse("M70 156C34 170 12 146 22 118C28 100 44 104 40 116")

    /// Everything but the arms.
    static func body(_ ctx: GraphicsContext, _ m: FlatLook.Moment, _ face: FlatLook.Face) {
        func fill(_ c: GraphicsContext, _ d: String, _ hex: UInt32) { c.fill(SVGPath.cached(d), with: .color(m.lit(hex))) }
        let sway = min(max(m.sway, -1.5), 1.5), t = ctx.about(70, 156, turn: 3 * sway)
        t.stroke(tail, with: .color(m.lit(fur)), style: StrokeStyle(lineWidth: 15, lineCap: .round))
        t.stroke(tail, with: .color(Color(hex: ink)), style: StrokeStyle(lineWidth: 15, dash: [8, 16], dashPhase: -14))
        t.line("M41 112L40 116", ink, 15)

        ctx.both { fill($0, "M74 160H94V170C94 174 70 174 68 168Z", cream); $0.line("M78 171V166M86 171V166", toe, 2) }
        ctx.shaded(trunk, m.lit(fur), m.lit(shade)) { b in
            b.fill(Path(ellipseIn: CGRect(x: 78, y: 128, width: 40, height: 48)), with: .color(m.lit(cream)))
            b.both { $0.shape("M58 142Q72 140 76 146Q70 150 58 150ZM60 156Q72 154 75 160Q70 163 60 163Z", ink) }
        }
        let ears = ctx.about(100, 72, sy: max(0.8, m.top))
        ears.both { $0.fill(Path(ellipseIn: CGRect(x: 32, y: 40, width: 36, height: 36)), with: .color(m.lit(fur))); $0.dot(50, 58, 10.5, red); $0.dot(50, 58, 4.5, 0xffd34d) }
        ctx.shaded(head, m.lit(fur), m.lit(shade)) { h in
            h.both { $0.shape("M40 92Q56 90 62 97Q56 102 40 101ZM40 110Q54 108 60 114Q54 119 40 118ZM66 46Q70 58 80 62Q76 50 78 44Z", ink) }
        }
        ctx.line("M89 62H111M91 71H109M87 80H113M100 62V80", ink, 5)
        ctx.both { $0.dot(76, 103, 17, cream); $0.oval(86, 125, 17, 13, cream) }
        ctx.oval(100, 130, 14, 10, cream)

        face.eyes.draw(ctx, apart: 24, y: 103, ink: ink) { e, _, dx, dy in
            e.oval(0, 0, 13, 13.5, 0x2fae6b); e.oval(dx * 0.4, dy * 0.4, 9, 11, ink)
        }
        if case .sad = face.eyes {} else { ctx.both { $0.shape("M62 84Q74 76 88 85Q86 90 80 87Q70 84 62 84Z", ink) } }

        let fangs = "M90 126.5L97 128L93 134ZM110 126.5L103 128L107 134Z"
        switch face.mouth {
        case .open:
            ctx.shape("M88 126Q100 130 112 126Q112 142 100 142Q88 142 88 126Z", 0xa02832); ctx.oval(100, 138, 6.5, 3.6, 0xff8f8a); ctx.shape(fangs, 0xffffff)
        case .o: ctx.oval(100, 131, 5.5, 6, 0xa02832)
        case .smile, .sad: break
        }
        ctx.line(face.mouth == .sad ? "M100 118V124M88 131Q94 124 100 124Q106 124 112 131" : "M100 118V124M100 124Q94 130 87 126M100 124Q106 130 113 126", ink, 3)
        ctx.shape("M91 112Q100 107 109 112Q108 119 100 121Q92 119 91 112Z", red)
        ctx.both { $0.oval(56, 124, 7, 4.5, 0xff7d5c); $0.dot(78, 123, 1.5, toe); $0.dot(74, 128, 1.5, toe) }
    }

    /// A striped arm from its shoulder to a paw at `hand`.
    static func arm(_ ctx: GraphicsContext, _ m: FlatLook.Moment, to hand: CGPoint) {
        let a = ctx.limb(from: CGPoint(x: hand.x < 100 ? 60 : 140, y: 136), to: hand)
        a.along.fill(Path(roundedRect: CGRect(x: -10.5, y: -10.5, width: a.long + 21, height: 21), cornerRadius: 10.5), with: .color(m.lit(hand.x < 100 ? fur : shade)))
        a.along.line("M\((a.long / 2).rounded()) -9V2", ink, 4.5)
        a.hand.dot(0, 0, 12.5, cream); a.hand.line("M11 -4H6M11 4H6", toe, 2)
    }

    static func hand(left: Bool, up: Double) -> CGPoint {
        let a = 0.75 + up * 0.85, long = 26 + min(up, 2) * 8
        return CGPoint(x: left ? 60 - long * sin(a) : 140 + long * sin(a), y: 136 + long * cos(a))
    }
}
