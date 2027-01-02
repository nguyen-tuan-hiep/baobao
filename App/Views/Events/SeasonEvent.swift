import SwiftUI

/// The seasonal events of Settings › Appearance: the seasons, then the festivals in the order of the year. Each has a scene to tap in place of Home's
/// greeting, something falling over the whole app, and a dressing for the main button.
/// To add one: a case here and its `Kit`, kept with its scene; a sound named after it (`<case>.wav`), if it has one; and its look on the app icons, in
/// `IconMaker`, which `scripts/icons.sh` draws for every mascot. Home, the picker and the icon picker follow from these.
enum SeasonEvent: String, CaseIterable {
    case none, spring, summer, autumn, winter, lunarNewYear, dragonBoat, midAutumn, halloween, christmas

    /// All that is the event's own.
    struct Kit {
        let name, note: String
        /// What the scene shows after so many taps, and what a tap does, for VoiceOver.
        let label: (_ taps: Int) -> (scene: String, tap: String)
        var height: CGFloat = 150
        /// How long after the last of `taps` the next one counts.
        var rest: (_ taps: Int) -> Double = { _ in 0 }
        /// Under Reduce Motion a tap shows one still moment: how it ends, or for what drifts away, partway.
        var still = 99.0
        let fall: Fall
        let scene: (GraphicsContext, CGSize, _ t: Double, Taps) -> Void
        /// Draws on a button whose face is this wide and high from the origin; `step` counts up as it moves.
        let pill: (GraphicsContext, _ w: CGFloat, _ h: CGFloat, _ step: Int) -> Void
    }
    /// What falls: how many, of what size and colours; `round` for snow and bubbles, or else scraps and leaves, which tumble. Bubbles go `up`. `flakes` is how many six-armed snowflakes come down among it.
    struct Fall { let count: Int, size: CGSize, colors: [UInt32]; var round = false, up = false, flakes = 0 }

    var kit: Kit? {
        switch self {
        case .none: nil
        case .spring: Spring.kit
        case .summer: Summer.kit
        case .autumn: Autumn.kit
        case .winter: Winter.kit
        case .lunarNewYear: LunarNewYear.kit
        case .dragonBoat: DragonBoat.kit
        case .midAutumn: MidAutumn.kit
        case .halloween: Halloween.kit
        case .christmas: ChristmasScene.kit
        }
    }
    var name: String { kit?.name ?? "None" }
    var note: String { kit?.note ?? "Just the greeting" }
    var height: CGFloat { kit?.height ?? 150 }

    func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps = Taps()) { kit?.scene(ctx, size, t, taps) }
}

/// The taps on a scene: how many in all, and the latest few, oldest first, by how many seconds ago and where.
struct Taps {
    var count = 0
    var recent: [(ago: Double, at: CGPoint)] = []
    /// Since the last one; long, if there was none.
    var ago: Double { recent.last?.ago ?? 99 }
}

/// Home is scrolling: its scene waits meanwhile, as drawing it took the frames the scrolling needed.
@MainActor @Observable final class HomeScroll {
    static let shared = HomeScroll()
    var moving = false
}

/// An event's scene on Home, for either mascot, to play with by tapping.
struct EventScene: View {
    let event: SeasonEvent
    @State private var count = 0
    @State private var recent: [(date: Date, at: CGPoint)] = []
    /// On screen, not scrolled away or under another page: out of sight it isn't drawn.
    @State private var scrolledTo = true
    @State private var uncovered = true
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    @Environment(\.accessibilityReduceMotion) private var reduce

    /// How far above its frame a scene may draw, behind the top bar, and below it, in the gap to the next card: what flies
    /// off the frame isn't cut at its edge.
    static let headroom: CGFloat = 110, footroom: CGFloat = 14

    var body: some View {
        Color.clear.overlay {
            // Pixel art: 30 frames a second is plenty.
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || !scrolledTo || !uncovered || HomeScroll.shared.moving)) { tl in
                let taps = Taps(count: count, recent: (reduce ? recent.suffix(1) : recent[...]).map { (reduce ? (event.kit?.still ?? 99) : max(0, tl.date.timeIntervalSince($0.date)), $0.at) })
                Canvas { ctx, size in
                    var ctx = ctx
                    ctx.translateBy(x: 0, y: Self.headroom)
                    event.draw(ctx, CGSize(width: size.width, height: event.height), t: reduce ? 1 : tl.date.timeIntervalSinceReferenceDate, taps: taps)
                }
            }
            // Under Reduce Motion nothing else redraws it for a new mascot.
            .id(mascot)
            .padding(.top, -Self.headroom).padding(.bottom, -Self.footroom)
            .allowsHitTesting(false)
        }
        .contentShape(.rect)
        .gesture(SpatialTapGesture().onEnded { tap in
            if !reduce, let last = recent.last, Date.now.timeIntervalSince(last.date) < (event.kit?.rest(count) ?? 0) { return }
            count += 1
            Sfx.play(Sfx.Sound(rawValue: event.rawValue))
            recent = recent.suffix(15) + [(.now, tap.location)]
        })
        // Out to the screen's edges on a phone: things leave at one and come back at the other.
        .padding(.horizontal, -16)
        .frame(maxWidth: .infinity).frame(height: event.height)
        .onScrollVisibilityChange(threshold: 0.01) { scrolledTo = $0 }
        .onAppear { uncovered = true }
        .onDisappear { uncovered = false }
        .sensoryFeedback(.impact(weight: .light), trigger: count)
        .accessibilityElement()
        .accessibilityLabel(event.kit?.label(count).scene ?? "")
        .accessibilityHint(event.kit?.label(count).tap ?? "")
        .accessibilityAddTraits(.isButton)
    }
}

extension View {
    /// The picked event's fall, over this page but under every bar and button of glass laid on it: the top bar's, the tab bar's, Chat's box.
    /// Not over the camera (`on` false), where it lay on the text to be read.
    func eventSky(_ on: Bool = true) -> some View { modifier(PageSky(on: on)) }
}
private struct PageSky: ViewModifier {
    /// iPad has one fall over the whole window (see RootView).
    @Environment(\.horizontalSizeClass) private var size
    @Environment(\.inner) private var inner
    let on: Bool
    func body(content: Content) -> some View {
        // The tab bar's too, here as every page has this.
        content.overlay { if on && size != .regular { EventSky() } }
            .overlay(alignment: .bottom) { if on && !inner && size != .regular { BarWash() } }
            .background { PageBar(inner: inner) }
            .onAppear { TabBarSlide.shared.pageCame() }
    }
}

struct EventSky: View {
    @AppStorage(Settings.event) private var event = SeasonEvent.none
    var body: some View { if event != .none { EventFall(event: event).ignoresSafeArea() } }
}

/// What falls over the whole app during an event; it never takes a tap, and under Reduce Motion there is none.
/// Core Animation moves it in the render server: redrawn by SwiftUI, it kept the CPU busy on every page.
struct EventFall: UIViewRepresentable {
    let event: SeasonEvent
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao
    @Environment(\.accessibilityReduceMotion) private var reduce

    func makeUIView(context: Context) -> Sky { Sky() }
    func updateUIView(_ sky: Sky, context: Context) {
        // Read here, so that a new mascot changes what falls.
        _ = mascot
        sky.show(reduce ? .none : event, flat: Pixels.flat)
    }

    final class Sky: UIView {
        private var event = SeasonEvent.none, flat = false

        func show(_ event: SeasonEvent, flat: Bool) {
            guard event != self.event || flat != self.flat else { return }
            self.event = event; self.flat = flat
            fill()
        }
        private var filled = CGSize.zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            // Light or dark: what falls has other colours.
            registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (sky: Sky, _) in sky.fill() }
            accessibilityElementsHidden = true
        }
        required init?(coder: NSCoder) { fatalError() }

        // Turned or resized: it has another width to spread over, and another way to fall.
        override func layoutSubviews() {
            super.layoutSubviews()
            // By a point or more: while the menu slides, its width is rounded a third of a point up and down, and each
            // refill threw everything falling to another place.
            if abs(bounds.width - filled.width) >= 1 || abs(bounds.height - filled.height) >= 1 { fill() }
        }

        private func fill() {
            layer.sublayers?.forEach { $0.removeFromSuperlayer() }
            filled = bounds.size
            guard filled.width > 0, filled.height > 0, let kind = event.kit?.fall else { return }
            // Fuller on white paper, where a thin one is lost.
            let light = traitCollection.userInterfaceStyle != .dark
            let round = kind.round, crystal = kind.flakes > 0 ? Self.crystal(flat: flat, light ? 0x86b2de : 0x8fbce6) : nil
            for i in 0..<kind.count + kind.flakes {
                let flake = i >= kind.count
                let seed = Double(i) * 97.31, speed = 20 + Double(i % 5) * 8, piece = CALayer()
                let x = (seed * 7.3).truncatingRemainder(dividingBy: filled.width), r = i % 3 == 0 ? kind.size.width : kind.size.width - 1
                piece.bounds.size = round ? CGSize(width: r, height: r) : kind.size
                piece.cornerRadius = round ? r / 2 : flat ? kind.size.height / 2 : 0
                // Flat, a scrap is a petal or a leaf: pointed at two corners.
                if flat && !round { piece.maskedCorners = [.layerMinXMinYCorner, .layerMaxXMaxYCorner] }
                if flake {
                    // 11 cells wide: 4, 5 or 6 of the screen's pixels to a cell, so pixel ones keep even squares.
                    let side = [44.0, 55, 66][i % 3] / 3
                    piece.bounds.size = CGSize(width: side, height: side); piece.cornerRadius = 0
                    piece.contents = crystal; piece.allowsEdgeAntialiasing = true; piece.opacity = light ? 0.75 : 0.6
                    if !flat { piece.minificationFilter = .nearest }
                } else { piece.backgroundColor = UIColor(Color(hex: kind.colors[i % kind.colors.count])).withAlphaComponent(light ? 1 : 0.7).cgColor }
                func loop(_ path: String, _ from: Double, _ to: Double, _ seconds: Double, back: Bool) {
                    let a = CABasicAnimation(keyPath: path)
                    a.fromValue = from; a.toValue = to; a.duration = seconds; a.autoreverses = back; a.repeatCount = .infinity
                    // Each starts partway, so they are spread out from the first moment; and by the clock, so that every
                    // tab, with a sky of its own, shows the same one.
                    a.timeOffset = seed + CACurrentMediaTime()
                    if back { a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut) }
                    // It drifts slowly: 30 frames a second is smooth, and saves the battery.
                    a.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
                    a.isRemovedOnCompletion = false  // goes on after the app comes back from the background
                    piece.add(a, forKey: path)
                }
                // Bubbles go up.
                let up = kind.up, top = -12.0, bottom = filled.height + 12
                loop("position.y", up ? bottom : top, up ? top : bottom, (filled.height + 24) / speed, back: false)
                loop("position.x", x - 10, x + 10, .pi / 0.7, back: true)
                if !round {
                    loop("transform.rotation.z", 0, 2 * .pi, 2 * .pi / 0.8, back: false)
                    loop("transform.scale.y", 1, 0.35, .pi / 2 / 1.7, back: true)
                }
                // A snowflake turns slowly, one to the left and the next to the right.
                if flake { loop("transform.rotation.z", 0, i % 2 == 0 ? 2 * .pi : -2 * .pi, 14, back: false) }
                layer.addSublayer(piece)
            }
        }

        private static func crystal(flat: Bool, _ hex: UInt32) -> CGImage? {
            UIGraphicsImageRenderer(size: CGSize(width: 22, height: 22)).image { r in
                let c = r.cgContext, blue = UIColor(Color(hex: hex))
                guard flat else {
                    blue.setFill()
                    let rows = ["....#.#....", ".#...#...#.", "..#..#..#..", "...#.#.#...", "#...###...#", ".#########."]
                    for (y, row) in (rows + rows.dropLast().reversed()).enumerated() {
                        for (x, cell) in row.enumerated() where cell == "#" { c.fill(CGRect(x: x * 2, y: y * 2, width: 2, height: 2)) }
                    }
                    return
                }
                blue.setStroke()
                c.setLineWidth(1.7); c.setLineCap(.round); c.translateBy(x: 11, y: 11)
                for _ in 0..<6 {
                    // An arm, and the two twigs on it.
                    c.move(to: .zero); c.addLine(to: CGPoint(x: 0, y: -9.8))
                    c.move(to: CGPoint(x: -3, y: -8.6)); c.addLine(to: CGPoint(x: 0, y: -5.8)); c.addLine(to: CGPoint(x: 3, y: -8.6))
                    c.rotate(by: .pi / 3)
                }
                c.strokePath()
            }.cgImage
        }
    }
}

/// An event's scene as a still picture, for the picker. A view of its own, so a tap there redraws only what changed.
struct EventPicture: View {
    let event: SeasonEvent
    /// Only so that a new mascot redraws it.
    let mascot: Mascot

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: 0.5, y: 0.5)
            // Stood on the bottom of the picture: scenes reach above their own height.
            ctx.translateBy(x: 0, y: size.height / 0.5 - event.height)
            event.draw(ctx, CGSize(width: size.width / 0.5, height: event.height), t: 1)
        }
        .id(mascot)
    }
}

/// What the scenes are drawn with: pixel art (or for a flat mascot its flat double, from `Flat`), keyframes, and the mascot in them.
enum Pixels {
    /// The picked mascot is drawn flat, and so is everything around it.
    static var flat: Bool { Mascot.current.flat != nil }
    static let cell: CGFloat = 4

    /// The value at `t` between keyframes (time, value), easing from each to the next.
    static func key(_ t: Double, _ frames: [(Double, Double)]) -> CGFloat {
        guard let next = frames.firstIndex(where: { $0.0 > t }) else { return CGFloat(frames.last!.1) }
        guard next > 0 else { return CGFloat(frames[0].1) }
        let a = frames[next - 1], b = frames[next], p = (t - a.0) / (b.0 - a.0)
        return CGFloat(a.1 + (b.1 - a.1) * p * p * (3 - 2 * p))
    }

    /// Pixel art: as `PixelArt.cells`; or `art`, the same picture for the flat mascots, 10 units to a cell.
    static func cells(_ ctx: GraphicsContext, _ rows: ArraySlice<String>, x: CGFloat, y: CGFloat, cell: CGFloat = cell, flat art: Flat.Art? = nil) {
        if let art, flat {
            var c = ctx
            c.translateBy(x: x, y: y); c.scaleBy(x: cell / 10, y: cell / 10)
            return art(c)
        }
        PixelArt.cells(ctx, rows, x: x, y: y, cell: cell, scene: true)
    }

    /// Art drawn as its left half, made whole.
    static func mirrored(_ half: [String]) -> [String] { half.map { $0 + String($0.reversed()) } }

    static func box(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, opacity: Double = 1) {
        let rect = CGRect(x: x, y: y, width: w, height: h), thin = min(w, h)
        // Flat, a small box is a dot, a thin one a bar with round ends, and the rest have soft corners.
        let path = !flat ? Path(rect) : max(w, h) <= 12.5 && max(w, h) < thin * 1.6 ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: thin <= 5 ? thin / 2 : min(6, thin * 0.35))
        ctx.fill(path, with: .color(.scene(hex).opacity(opacity)))
    }

    /// A ball of pixels (snow, rice, the moon), shaded on its left and bottom.
    static func ball(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, r: CGFloat, lit: UInt32 = 0xeaf4fb, shade: UInt32 = 0xb7d0ee) {
        if flat { return Flat.ball(ctx, x, y, r, lit, shade) }
        let n = Int((r / cell).rounded(.up))
        for j in -n...n {
            for i in -n...n where CGFloat(i * i + j * j) * cell * cell <= r * r {
                box(ctx, x + CGFloat(i) * cell, y + CGFloat(j) * cell, cell + 0.3, cell + 0.3, CGFloat(j - i) * cell > r * 0.75 ? shade : lit)
            }
        }
    }

    static func han(_ ctx: GraphicsContext, _ text: String, x: CGFloat, y: CGFloat, size: CGFloat, _ hex: UInt32) {
        ctx.draw(Text(text).font(.custom("LXGW WenKai GB", fixedSize: size)).bold().foregroundStyle(Color(hex: hex)), at: CGPoint(x: x, y: y))
    }

    static func blink(_ t: Double) -> Bool { t.truncatingRemainder(dividingBy: 3.4) < 0.16 }

    /// The mascot at half size, its feet at `ground`, in a 200-point box of its own from `x`. `rise` and `lean` are as in
    /// `PixelMascot.draw` (Baobao squashes and stretches instead); `turn` is its width as it spins; `tilt`, in degrees, is
    /// about its feet, or about its middle when it flies. `hand` is where the left hand reaches, in the box;
    /// `dress` draws in the box too, over the mascot and moving with its head.
    static func mascot(_ ctx: GraphicsContext, x: CGFloat, ground: CGFloat, rise: CGFloat = 0, lean: CGFloat = 0, turn: CGFloat = 1, tilt: Double = 0, flying: Bool = false,
                       hand: CGPoint? = nil, waving: Bool = false, raised: Double = 1, happy: Bool = false, cool: Bool = false, blink: Bool = false, dress: (GraphicsContext) -> Void = { _ in }) {
        var m = ctx
        m.translateBy(x: x, y: ground - 80)
        m.scaleBy(x: 0.5, y: 0.5)
        let pivot: CGFloat = flying ? 110 : 160
        m.translateBy(x: 100, y: pivot)
        m.rotate(by: .degrees(tilt))
        // Never thinner than half: a mascot has a side too.
        m.scaleBy(x: turn < 0 ? min(-0.55, turn) : max(0.55, turn), y: 1)
        m.translateBy(x: -100, y: -pivot)
        // In the air there is no shadow at its feet.
        if flying { m.clip(to: Path(CGRect(x: -100, y: -100, width: 400, height: 260))) }
        if !Pixels.flat {
            PixelMascot.draw(m, eyes: cool ? .cool : blink ? .closed : happy ? .happy : .open(dx: -4), waving: waving, rise: rise, lean: lean, hand: hand)
            m.translateBy(x: lean * 10, y: -rise * 10)
        } else {
            m.translateBy(x: 100 + lean * 6, y: 160)
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -168)
            // His short arm turns to where the hand would be: down, out, or up.
            MascotMark(mood: cool ? .cool : happy ? .happy : .idle, blink: blink, pose: MascotPose(armL: hand.map { min(2.2, max(0.2, (150 - $0.y) / 50)) } ?? 0.15, armR: waving ? 0.15 + 1.75 * raised : 0.15)).paint(m)
            m.translateBy(x: 0, y: 8)
        }
        dress(m)
    }
}
