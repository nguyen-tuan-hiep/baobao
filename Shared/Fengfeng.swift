import SwiftUI

/// Fengfeng, the phoenix (flat, 200-point box): a bird of its own, with no part of Baobao's. It stands on its feet at y 170, its face
/// about (100, 106) and the top of its head at 54, where the poses' props look for them; its long tail sweeps up on the left, the side they leave free.
enum Fengfeng {
    private static let red: UInt32 = 0xee4136, wine: UInt32 = 0xb8283a, orange: UInt32 = 0xff8126, gold: UInt32 = 0xffc53a, cream: UInt32 = 0xffe9b8, amber: UInt32 = 0xf0951e, ink: UInt32 = 0x2e1020, jade: UInt32 = 0x17b8a6
    private static let head = "M100 54C130 54 148 74 148 98C148 106 153 112 160 115C150 121 142 120 137 118C128 130 114 136 100 136C86 136 72 130 63 118C58 120 50 121 40 115C47 112 52 106 52 98C52 74 70 54 100 54Z"
    private static let chest = "M68 118C58 140 66 162 100 162C134 162 142 140 132 118Z"

    /// Everything but the wings.
    static func body(_ ctx: GraphicsContext, _ m: FlatLook.Moment, _ face: FlatLook.Face) {
        func fill(_ c: GraphicsContext, _ d: String, _ hex: UInt32) { c.fill(SVGPath.cached(d), with: .color(m.lit(hex))) }
        let sway = min(max(m.sway, -1.5), 1.5)

        // The tail: three plumes, each with a jade eye, swaying one after another.
        let base = ctx.about(112, 162, sx: 0.92, sy: 0.92)
        for (i, (plume, hex, x, y, turn, size)) in [
            ("M112 162C60 182 -4 150 12 74C18 128 60 150 112 140Z", wine, 12, 70, 8, 1.1),
            ("M112 160C66 168 14 130 38 50C36 108 74 138 112 136Z", orange, 39, 44, 14, 1.1),
            ("M112 164C70 186 26 176 10 128C30 158 70 162 112 148Z", gold, 11, 122, -16, 0.95),
        ].enumerated() as EnumeratedSequence<[(String, UInt32, CGFloat, CGFloat, Double, CGFloat)]> {
            let t = base.about(112, 154, turn: sway * (1 + 0.6 * Double(i)))
            fill(t, plume, hex)
            var e = t
            e.translateBy(x: x, y: y); e.rotate(by: .degrees(turn)); e.scaleBy(x: size, y: size)
            fill(e, "M0 -20C13 -10 13 8 0 18C-13 8 -13 -10 0 -20Z", gold); fill(e, "M0 -13C9 -6 9 7 0 13C-9 7 -9 -6 0 -13Z", wine)
            e.oval(0, 1, 5.8, 8, jade); e.oval(0, 3, 2.8, 4, 0x0e4f6e)
        }

        for x in ["86 156V170M77 170L86 165L95 170", "114 156V170M105 170L114 165L123 170"] { ctx.line("M" + x, amber, 4.5) }
        var b = ctx
        b.clip(to: SVGPath.cached(chest))
        fill(b, chest, wine); fill(b.about(100, 140, sx: 0.88), chest, red)
        // Its breast feathers, a row over a row.
        for (y, hex, xs) in [(150, orange, [76, 88, 100, 112, 124]), (140, gold, [70, 82, 94, 106, 118, 130]), (130, cream, [76, 88, 100, 112, 124])] as [(CGFloat, UInt32, [CGFloat])] {
            for x in xs { b.fill(Path(ellipseIn: CGRect(x: x - 7.5, y: y - 10, width: 15, height: 20)), with: .color(m.lit(hex))) }
        }

        // The crest: five fine stems fanned out behind the head, each tipped with jade like the tail.
        let crest = ctx.about(100, 62, turn: sway * 1.5, sy: m.top)
        for (turn, long) in [(-56.0, 36.0), (-28, 43), (0, 47), (28, 43), (56, 36)] as [(Double, CGFloat)] {
            var f = crest
            f.translateBy(x: 100, y: 62); f.rotate(by: .degrees(turn))
            f.fill(Path(CGRect(x: -1.3, y: -long, width: 2.6, height: long)), with: .color(m.lit(gold)))
            f.fill(Path(ellipseIn: CGRect(x: -7, y: -long - 8, width: 14, height: 16)), with: .color(m.lit(gold)))
            f.oval(0, 0.5 - long, 4.4, 5.2, jade); f.oval(0, 1.5 - long, 2, 2.4, 0x0e4f6e)
        }
        var h = ctx
        h.clip(to: SVGPath.cached(head))
        fill(h, head, wine); h.translateBy(x: -8, y: -5); fill(h, head, red)
        // A jewel on its brow.
        fill(ctx, "M100 80C94 74 91 69 100 60C109 69 106 74 100 80Z", gold); ctx.oval(100, 71, 3, 4, jade)

        ctx.both { fill($0, "M98 116C90 129 66 127 57 113C54 107 50 102 43 99C50 78 92 72 98 116Z", cream); $0.oval(63, 122, 8.5, 5, 0xff8f6a) }
        eyes(ctx, face.eyes)
        beak(ctx, face.mouth)
    }

    // MARK: Face

    private static func eyes(_ ctx: GraphicsContext, _ eyes: FlatLook.Face.Eyes) {
        func open(_ c: GraphicsContext, _ x: CGFloat, _ dx: CGFloat, _ dy: CGFloat) {
            let x = x + dx * 0.5, y = 106 + dy * 0.5
            c.oval(x, y, 11.5, 14.5, ink); c.oval(x, y + 7.5, 7.5, 5.5, jade)
            c.oval(x + 4, y - 6, 4.6, 5, 0xffffff); c.dot(x - 4.5, y + 3, 2.2, 0xffffff)
        }
        // A long lash that turns up at its outer end: the "phoenix eye".
        func lash(_ c: GraphicsContext) { c.line("M89 94Q77 85 66 97L57 94", ink, 4) }
        switch eyes {
        case .open(let dx, let dy):
            open(ctx, 78, dx, dy); open(ctx, 122, dx, dy); ctx.both(lash)
        case .wink:
            open(ctx, 78, 0, 0); lash(ctx)
            ctx.about(100, 0, sx: -1).line("M90 111Q78 95 66 110L56 104", ink, 5)
        case .happy: ctx.both { $0.line("M90 111Q78 95 66 110L56 104", ink, 5) }
        case .shut: ctx.both { $0.line("M90 106Q78 118 66 107L56 103", ink, 5) }
        case .squint: ctx.both { $0.line("M90 108H66L56 103", ink, 5) }; ctx.shape("M156 72Q150 82 156 86Q162 82 156 72Z", 0x7cc4ff)
        case .sad:
            open(ctx, 78, 0, 5); open(ctx, 122, 0, 5)
            ctx.both { $0.line("M62 95L84 87", ink, 4) }
            ctx.shape("M66 122Q61 130 66 134Q71 130 66 122Z", 0x7cc4ff)
        case .starry: for x in [78.0, 122.0] { ctx.fill(Icon.starPath(x, 107, 13), with: .color(Palette.streak)) }
        case .cool(let up): MascotMark.sunglasses(ctx.about(0, 0), y: up - 11)
        }
    }

    private static func beak(_ ctx: GraphicsContext, _ mouth: FlatLook.Face.Mouth) {
        switch mouth {
        case .open: ctx.shape("M90 121Q91 138 100 138Q109 138 110 121Z", 0x9c2430); ctx.oval(100, 133, 5.5, 4, 0xff8f8a)
        case .o: ctx.oval(100, 126, 6, 7, 0x9c2430)
        case .smile: ctx.line("M89 122Q94 128 100 127Q106 128 111 122", 0x9c2430, 3)
        case .sad: ctx.line("M90 129Q100 121 110 129", 0x9c2430, 3.5)
        }
        ctx.shape("M87 119C89 111 95 107 100 107C105 107 111 111 113 119C108 121 104 123 100 128C96 123 92 121 87 119Z", 0xffb524)
        ctx.shape("M100 107C105 107 111 111 113 119C108 121 104 123 100 128C103 121 103 113 100 107Z", amber)
    }

    // MARK: Wings

    /// A wing from its shoulder to a "hand" at `hand`, with the long feathers spread past it.
    static func wing(_ ctx: GraphicsContext, _ m: FlatLook.Moment, to hand: CGPoint) {
        let left = hand.x < 100, from = CGPoint(x: left ? 62 : 138, y: 138), dx = hand.x - from.x, dy = hand.y - from.y, long = max(18, hypot(dx, dy))
        var w = ctx
        w.translateBy(x: from.x, y: from.y); w.rotate(by: .radians(atan2(dy, dx)))
        // The pale feather is the upper one of a wing held low, on either side.
        let up: Double = left ? 1 : -1
        for (turn, hex, size) in [(-32.0, wine, 0.8), (-12, red, 0.95), (8, gold, 1.05), (28, cream, 0.85)] as [(Double, UInt32, CGFloat)] {
            var f = w
            f.translateBy(x: long * 0.55, y: 0); f.rotate(by: .degrees(turn * up)); f.scaleBy(x: size, y: size)
            f.fill(SVGPath.cached("M-6 0C2 -11 20 -11 32 0C20 9 2 9 -6 0Z"), with: .color(m.lit(hex)))
        }
        w.fill(Path { p in
            p.move(to: CGPoint(x: -10, y: 0))
            p.addCurve(to: CGPoint(x: long * 0.9, y: -3), control1: CGPoint(x: -10, y: -13), control2: CGPoint(x: long * 0.5, y: -14))
            p.addCurve(to: CGPoint(x: long * 0.5, y: 11), control1: CGPoint(x: long * 0.95, y: 3), control2: CGPoint(x: long * 0.8, y: 9))
            p.addCurve(to: CGPoint(x: -10, y: 0), control1: CGPoint(x: 0, y: 14), control2: CGPoint(x: -10, y: 10))
        }, with: .color(m.lit(orange)))
    }

    /// Where the hand is with the wing raised by `up` radians from hanging, as `MascotPose` counts it.
    static func hand(left: Bool, up: Double) -> CGPoint {
        let a = 0.9 + up * 0.8
        return CGPoint(x: left ? 62 - 28 * sin(a) : 138 + 28 * sin(a), y: 138 + 28 * cos(a))
    }
}
