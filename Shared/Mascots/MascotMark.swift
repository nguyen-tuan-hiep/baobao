import SwiftUI

// MARK: - Baobao, the steamed-bun mascot (flat style, matching images/baobao.png; 200×200 box)

enum Mood { case idle, happy, sad, thinking, starry, cool }

/// Baobao's moving parts, for animating it: how far each arm is raised (radians), the pleated top's stretch,
/// how far above its eyes the sunglasses sit (in the 200-point box), and how flame-lit it is (0 to 1).
struct MascotPose { var armL = 0.0, armR = 0.0, top = 1.0, glassesY = 0.0, warmth = 0.0 }

struct MascotMark: View {
    var mood: Mood = .idle
    var blink = false
    var pose = MascotPose()
    /// This mascot, whichever is picked: for the picker's pictures.
    var only: Mascot?
    @AppStorage(Settings.mascot) var mascot = Mascot.baobao

    private static let bun = SVGPath.parse("M28 140C28 88 60 54 100 54C140 54 172 88 172 140C172 160 148 168 100 168C52 168 28 160 28 140Z")
    private static let mouth = SVGPath.parse("M87 126H113Q111 145 100 145Q89 145 87 126Z")
    private static let happyEyes = SVGPath.parse("M70 121Q77 111 84 121M116 121Q123 111 130 121")
    private static let shutEyes = SVGPath.parse("M67 112Q78 121 89 112M111 112Q122 121 133 112")
    private static let sadBrows = SVGPath.parse("M62 96L82 88M118 88L138 96")
    private static let sadMouth = SVGPath.parse("M90 139Q100 129 110 139")
    private static let tear = SVGPath.parse("M86 124Q81 132 86 136Q91 132 86 124Z")
    private static let squint = SVGPath.parse("M70 119H86M114 119H130")
    private static let wavyMouth = SVGPath.parse("M91 133Q95.5 129 100 133Q104.5 137 109 133")
    private static let sweat = SVGPath.parse("M150 78Q144 88 150 92Q156 88 150 78Z")

    // Flat fills only: one cut shade, no gradients or glow.
    private static let face = Color(hex: 0x3a2418), mouthFill = Color(hex: 0xb8473f), tongue = Color(hex: 0xf08a82), drop = Color(hex: 0x7cc4ff)

    /// A five-point star for the starry eyes.
    private static func star(at c: CGPoint, r: CGFloat) -> Path {
        Path { p in
            for i in 0..<10 {
                let a = Double(i) * .pi / 5 - .pi / 2, rr = i.isMultiple(of: 2) ? r : r * 0.45
                let pt = CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
        }
    }

    var body: some View {
        draw().id(only ?? mascot)
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
    }

    private func draw() -> some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 200
            ctx.translateBy(x: (size.width - 200 * s) / 2, y: (size.height - 200 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            paint(ctx)
        }
    }

    /// Baobao in a 200-point box, for drawing it into another picture.
    func paint(_ ctx: GraphicsContext) {
        // The setting itself, not `mascot`: outside a view that never changes.
        let picked = only ?? .current
        guard let look = picked.flat else {
            var e: PixelMascot.Eyes = switch mood {
            case .idle: .open()
            case .happy: .happy
            case .sad: .sad
            case .thinking: .open(dx: 4, dy: -4)
            case .starry: .star
            case .cool: .cool
            }
            if blink { e = .closed }
            // No poses on the pages: it stands as it is, and only its face and its bob follow.
            PixelMascot.draw(ctx, look: picked, eyes: e, w: (pose.top - 1) * 14)
            return
        }
        let ink = Self.face, moment = FlatLook.Moment(sway: (pose.top - 1) * 12, top: pose.top, warmth: pose.warmth)
        ctx.fill(Path(ellipseIn: CGRect(x: 44, y: 160, width: 112, height: 14)), with: .color(.black.opacity(0.1)))
        if let own = look.own {
            let eyes: FlatLook.Face.Eyes = switch mood {
            case .cool: .cool(up: pose.glassesY)
            case _ where blink: .shut
            case .idle: .open()
            case .happy: .happy
            case .sad: .sad
            case .thinking: .squint
            case .starry: .starry
            }
            own.body(ctx, moment, .init(eyes: eyes, mouth: mood == .sad ? .sad : mood == .thinking ? .smile : .open))
            for left in [true, false] { own.arm(ctx, moment, own.hand(left, left ? pose.armL : pose.armR)) }
            return
        }
        // The dough in its shade, then the lit dough shifted up-left: the shade is the crescent left on the right and bottom.
        var dough = ctx
        dough.clip(to: Self.bun)
        dough.fill(Self.bun, with: .color(moment.lit(look.shade)))
        dough.translateBy(x: -13, y: -8)
        dough.fill(Self.bun, with: .color(moment.lit(look.fur)))
        look.over(ctx, moment)
        for side in [-1.0, 1.0] {
            // Each arm swings from its shoulder; raised, it turns up and out.
            var a = ctx
            a.translateBy(x: 100 + side * 58, y: 124)
            a.rotate(by: .radians(-side * (side < 0 ? pose.armL : pose.armR)))
            a.translateBy(x: side * 10, y: 12)
            a.rotate(by: .degrees(side * 18))
            a.fill(Path(ellipseIn: CGRect(x: -12, y: -15, width: 24, height: 30)), with: .color(moment.lit(look.arm)))
        }
        for cx in [64.0, 136.0] { ctx.fill(Path(ellipseIn: CGRect(x: cx - 11, y: 127, width: 22, height: 13)), with: .color(Color(hex: look.cheek))) }
        func openMouth() {
            ctx.fill(Self.mouth, with: .color(Self.mouthFill))
            var t = ctx
            t.clip(to: Self.mouth)
            t.fill(Path(ellipseIn: CGRect(x: 91, y: 134, width: 18, height: 14)), with: .color(Self.tongue))
        }
        // Big whites, dark pupils and a catchlight, as on the posed Baobao; shut for a blink.
        func eyes(look: CGFloat) {
            if blink { ctx.stroke(Self.shutEyes, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round)); return }
            for x in [78.0, 122.0] { ctx.oval(x, 111, 14, 16.5, 0xffffff); ctx.oval(x, 113 + look, 8.5, 10, 0x3a2418); ctx.dot(x + 3.5, 108 + look, 3.5, 0xffffff) }
        }
        switch mood {
        case .idle:
            eyes(look: 0)
            openMouth()
        case .happy:
            ctx.stroke(Self.happyEyes, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            openMouth()
        case .sad:
            eyes(look: 4)
            ctx.stroke(Self.sadBrows, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ctx.stroke(Self.sadMouth, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            ctx.fill(Self.tear, with: .color(Self.drop))
        case .thinking:
            ctx.stroke(Self.squint, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
            ctx.stroke(Self.wavyMouth, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
            ctx.fill(Self.sweat, with: .color(Self.drop))
        case .starry:
            for cx in [78.0, 122.0] { ctx.fill(Self.star(at: CGPoint(x: cx, y: 117), r: 11), with: .color(Palette.streak)) }
            openMouth()
        case .cool:
            Self.sunglasses(ctx, y: pose.glassesY)
            openMouth()
        }
    }

    /// Where the picked flat mascot's hand is with its arm raised `up`, in its box.
    static func hand(left: Bool, up: Double) -> CGPoint {
        if let own = Mascot.current.flat?.own { return own.hand(left, up) }
        // Baobao's arm, as `paint` turns it from the shoulder.
        let side = left ? -1.0 : 1.0, a = -side * up
        return CGPoint(x: 100 + side * 58 + side * 10 * cos(a) - 12 * sin(a), y: 124 + side * 10 * sin(a) + 12 * cos(a))
    }

    /// Two wide lenses on a bridge, each with a white glint.
    static func sunglasses(_ ctx: GraphicsContext, y: CGFloat) {
        var ctx = ctx
        ctx.translateBy(x: 0, y: y)
        ctx.stroke(Path { $0.move(to: CGPoint(x: 56, y: 110)); $0.addLine(to: CGPoint(x: 144, y: 110)) }, with: .color(face), lineWidth: 5)
        for x in [58.0, 104.0] {
            let lens = Path(roundedRect: CGRect(x: x, y: 106, width: 38, height: 22), cornerRadii: .init(topLeading: 4, bottomLeading: 14, bottomTrailing: 11, topTrailing: 4))
            ctx.fill(lens, with: .color(face))
            var g = ctx
            g.clip(to: lens)
            g.fill(Path { p in
                p.move(to: CGPoint(x: x + 10, y: 106)); p.addLine(to: CGPoint(x: x + 18, y: 106))
                p.addLine(to: CGPoint(x: x + 8, y: 128)); p.addLine(to: CGPoint(x: x, y: 128)); p.closeSubpath()
            }, with: .color(.white.opacity(0.85)))
        }
    }
}
