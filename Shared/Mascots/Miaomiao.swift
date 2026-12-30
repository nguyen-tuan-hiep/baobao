import SwiftUI

/// Miaomiao, the lucky cat (flat, 200-point box): a sitting calico with tall ears, whiskers, one gold eye and one blue, as the luckiest
/// have, and a bell on a red collar. A raised paw shows its pads. Its tail curls up on the left, the side the poses' props leave free.
enum Miaomiao {
    private static let white: UInt32 = 0xfffaf2, shade: UInt32 = 0xddd2d6, orange: UInt32 = 0xf59a3c, black: UInt32 = 0x443c48, pink: UInt32 = 0xff9fae, ink: UInt32 = 0x2b1a1c, toe: UInt32 = 0xc9bcc2
    private static let head = "M100 58C116 58 130 60 138 68C152 80 158 96 154 108C150 124 128 132 100 132C72 132 50 124 46 108C42 96 48 80 62 68C70 60 84 58 100 58Z"
    private static let trunk = "M78 118C64 134 56 152 62 164C66 171 134 171 138 164C144 152 136 134 122 118Z"
    private static let tail = SVGPath.parse("M66 160C30 172 10 148 20 122C26 104 14 94 20 82")

    /// Everything but the arms.
    static func body(_ ctx: GraphicsContext, _ m: FlatLook.Moment, _ face: FlatLook.Face) {
        func fill(_ c: GraphicsContext, _ d: String, _ hex: UInt32) { c.fill(SVGPath.cached(d), with: .color(m.lit(hex))) }
        let sway = min(max(m.sway, -1.5), 1.5), t = ctx.about(66, 160, turn: 3 * sway)
        t.stroke(tail, with: .color(m.lit(white)), style: StrokeStyle(lineWidth: 14, lineCap: .round))
        t.stroke(tail.trimmedPath(from: 0.8, to: 1), with: .color(m.lit(black)), style: StrokeStyle(lineWidth: 14, lineCap: .round))

        ctx.shaded(trunk, m.lit(white), m.lit(shade)) { fill($0, "M124 118C120 136 128 150 146 152V110Z", orange) }
        ctx.both { $0.fill(Path(ellipseIn: CGRect(x: 71, y: 158.5, width: 26, height: 15)), with: .color(m.lit(white))); $0.line("M80 171V167M87 171V167", toe, 2) }
        let ears = ctx.about(100, 80, sy: max(0.8, m.top))
        for (e, hex) in [(ears, orange), (ears.about(100, 0, sx: -1), black)] {
            fill(e, "M50 88C44 66 44 44 50 34C52 31 55 31 58 33C70 42 82 54 88 64Z", hex); e.shape("M56 76C52 62 52 52 55 45C64 52 71 58 76 65Z", pink)
        }
        ctx.shaded(head, m.lit(white), m.lit(shade)) { h in
            fill(h, "M40 50H94C96 70 88 84 72 88C58 91 50 98 44 108L30 100Z", orange)
            fill(h, "M160 50H112C110 66 120 78 134 80C146 82 152 90 158 104L170 90Z", black)
        }

        face.eyes.draw(ctx, apart: 23, y: 102, ink: ink) { e, left, dx, dy in
            let x = dx * 0.4, y = dy * 0.4
            e.oval(0, 0, 13, 14, ink); e.oval(0, 1, 10.5, 11.5, left ? 0xffc53a : 0x52b8f0); e.oval(0, 6, 7, 5, left ? 0xe8901c : 0x2a7fd0); e.oval(x, y, 4.4, 9.5, ink)
            e.line("M-13 -5Q-11 -13 0 -14.5M-13 -5L-19 -7", ink, 3.5)
        }

        switch face.mouth {
        case .open: ctx.shape("M93 121Q100 125 107 121Q107 131 100 131Q93 131 93 121Z", 0xa83a48); ctx.oval(100, 128, 4, 2.6, 0xff9a98)
        case .o: ctx.oval(100, 125, 4.5, 5, 0xa83a48)
        case .smile, .sad: break
        }
        ctx.line(face.mouth == .sad ? "M100 117V119M90 126Q95 119 100 119Q105 119 110 126" : "M100 117V119Q98 124 92 123Q87 122 86 118M100 119Q102 124 108 123Q113 122 114 118", ink, 3)
        ctx.shape("M94 111Q100 109 106 111Q105 116 100 117.5Q95 116 94 111Z", 0xf0708a)
        ctx.both { $0.oval(62, 115, 8.5, 5, 0xffb0b4); $0.line("M54 107L36 103M54 113L35 114", 0xb7a6ac, 2.2) }

        ctx.line("M74 133Q100 143 126 133", 0xd8343c, 8)
        ctx.dot(100, 143, 8.5, 0xd98a00); ctx.dot(100, 142, 8.5, 0xffc83d); ctx.line("M94 142H106", 0x8a5a12, 2); ctx.dot(100, 146, 1.8, 0x8a5a12)
    }

    /// A slim arm from its shoulder to a paw at `hand`.
    static func arm(_ ctx: GraphicsContext, _ m: FlatLook.Moment, to hand: CGPoint) {
        let a = ctx.limb(from: CGPoint(x: hand.x < 100 ? 68 : 132, y: 134), to: hand)
        for (r, hex) in [(CGFloat(9.5), shade), (8, hand.x < 100 ? white : 0xf3ebea)] {
            a.along.fill(Path(roundedRect: CGRect(x: -r, y: -r, width: a.long + r * 2, height: r * 2), cornerRadius: r), with: .color(m.lit(hex)))
        }
        a.hand.fill(Path(ellipseIn: CGRect(x: -11.5, y: -11.5, width: 23, height: 23)), with: .color(m.lit(white)))
        if hand.y < 129 { a.hand.oval(-1, 0, 4.2, 5, pink); for y in [-5.5, 0, 5.5] { a.hand.dot(7 - abs(y) * 0.3, y, 2.2, pink) } } else { a.hand.line("M10 -3.6H6M10 3.6H6", toe, 2) }
    }

    static func hand(left: Bool, up: Double) -> CGPoint {
        let a = 0.46 + up * 0.95, long = 27 + min(up, 2) * 10
        return CGPoint(x: left ? 68 - long * sin(a) : 132 + long * sin(a), y: 134 + long * cos(a))
    }
}
