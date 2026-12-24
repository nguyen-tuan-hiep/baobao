import SwiftUI

/// The seasonal events of Settings › Appearance: the seasons, then the festivals in the order of the year. Each has a scene to tap in place of Home's
/// greeting, and something falling over the whole app.
enum SeasonEvent: String, CaseIterable {
    case none, spring, summer, autumn, winter, lunarNewYear, dragonBoat, midAutumn, halloween, christmas

    var name: String {
        switch self {
        case .none: "None"
        case .spring: "Spring"
        case .summer: "Summer"
        case .autumn: "Autumn"
        case .winter: "Winter"
        case .lunarNewYear: "Lunar New Year"
        case .dragonBoat: "Dragon Boat"
        case .midAutumn: "Mid-Autumn"
        case .halloween: "Halloween"
        case .christmas: "Christmas"
        }
    }
    var note: String {
        switch self {
        case .none: "Just the greeting"
        case .spring: "春天 · Fly a kite"
        case .summer: "夏天 · Tricks in the sea"
        case .autumn: "秋天 · Hide in the leaves"
        case .winter: "冬天 · Shake the snow globe"
        case .lunarNewYear: "春节 · A lion after red envelopes"
        case .dragonBoat: "端午节 · Race the zongzi"
        case .midAutumn: "中秋节 · Lanterns by the moon"
        case .halloween: "万圣节 · A new costume each tap"
        case .christmas: "圣诞节 · A snowman and skates"
        }
    }
    /// What the scene shows, and what a tap does, for VoiceOver.
    func label(_ taps: Int) -> (scene: String, tap: String) {
        switch self {
        case .none: ("", "")
        case .spring: ("Mascot flying a kite", "Sends the kite there and plants a flower")
        case .summer: ("Mascot in a swimming ring", "Does a trick out of the water")
        case .autumn: ("Mascot in a heap of leaves", "Moves it to another heap")
        case .winter: ("Mascot in a snow globe", "Shakes the globe")
        case .lunarNewYear: ("Mascot in a lion dance", "Throws a red envelope")
        case .dragonBoat: ("Mascot racing a dragon boat", "Rows harder")
        case .midAutumn: ("Mascot rocking in a crescent moon", "Lets a lantern go")
        case .halloween: ("Mascot dressed as a " + ["witch", "pumpkin", "ghost", "vampire"][taps % 4], "Changes costume")
        case .christmas: taps % 2 == 1 ? ("Mascot on ice skates", "Builds a snowman") : ("Mascot beside a snowman", "Goes skating")
        }
    }
    var height: CGFloat { self == .christmas ? 132 : 150 }
    /// How long after the last of `taps` the next one counts. The snowman isn't interrupted.
    func rest(_ taps: Int) -> Double {
        switch self {
        case .christmas: taps % 2 == 1 ? 0.5 : 4.5
        case .halloween: 0.7
        case .lunarNewYear, .spring: 0.3
        case .summer: 1.3
        case .autumn: 0.95
        case .winter: 0.5
        default: 0
        }
    }
    /// Under Reduce Motion a tap shows one still moment: how it ends, or for what drifts away, partway.
    var still: Double { self == .dragonBoat || self == .midAutumn ? 1.2 : 99 }

    func draw(_ ctx: GraphicsContext, _ size: CGSize, t: Double, taps: Taps = Taps()) {
        switch self {
        case .none: break
        case .spring: Spring.draw(ctx, size, t: t, taps: taps)
        case .summer: Summer.draw(ctx, size, t: t, taps: taps)
        case .autumn: Autumn.draw(ctx, size, t: t, taps: taps)
        case .winter: Winter.draw(ctx, size, t: t, taps: taps)
        case .lunarNewYear: LunarNewYear.draw(ctx, size, t: t, taps: taps)
        case .dragonBoat: DragonBoat.draw(ctx, size, t: t, taps: taps)
        case .midAutumn: MidAutumn.draw(ctx, size, t: t, taps: taps)
        case .halloween: Halloween.draw(ctx, size, t: t, taps: taps)
        case .christmas: ChristmasScene.draw(ctx, size, t: t, since: taps.ago, skating: taps.count % 2 == 1)
        }
    }
}

/// The taps on a scene: how many in all, and the latest few, oldest first, by how many seconds ago and where.
struct Taps {
    var count = 0
    var recent: [(ago: Double, at: CGPoint)] = []
    /// Since the last one; long, if there was none.
    var ago: Double { recent.last?.ago ?? 99 }
}

/// An event's scene on Home, for either mascot, to play with by tapping.
struct EventScene: View {
    let event: SeasonEvent
    @State private var count = 0
    @State private var recent: [(date: Date, at: CGPoint)] = []
    /// On screen, not scrolled away or under another page: out of sight it isn't drawn.
    @State private var scrolledTo = true
    @State private var uncovered = true
    @AppStorage(Settings.mascot) private var mascot = "baobao"
    @Environment(\.accessibilityReduceMotion) private var reduce

    /// How far above its frame a scene may draw, behind the top bar, and below it, in the gap to the next card: what flies
    /// off the frame isn't cut at its edge.
    static let headroom: CGFloat = 110, footroom: CGFloat = 14

    var body: some View {
        Color.clear.overlay {
            // Pixel art: 30 frames a second is plenty.
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduce || !scrolledTo || !uncovered)) { tl in
                let taps = Taps(count: count, recent: (reduce ? recent.suffix(1) : recent[...]).map { (reduce ? event.still : max(0, tl.date.timeIntervalSince($0.date)), $0.at) })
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
            if !reduce, let last = recent.last, Date.now.timeIntervalSince(last.date) < event.rest(count) { return }
            count += 1
            Sfx.Sound(rawValue: event.rawValue).map(Sfx.play)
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
        .accessibilityLabel(event.label(count).scene)
        .accessibilityHint(event.label(count).tap)
        .accessibilityAddTraits(.isButton)
    }
}

/// What falls over the whole app during an event; it never takes a tap, and under Reduce Motion there is none.
/// Core Animation moves it in the render server: redrawn by SwiftUI, it kept the CPU busy on every page.
struct EventFall: UIViewRepresentable {
    let event: SeasonEvent
    @Environment(\.accessibilityReduceMotion) private var reduce

    func makeUIView(context: Context) -> Sky { Sky() }
    func updateUIView(_ sky: Sky, context: Context) { sky.event = reduce ? .none : event }

    final class Sky: UIView {
        var event = SeasonEvent.none { didSet { if event != oldValue { fill() } } }
        private var filled = CGSize.zero

        override init(frame: CGRect) {
            super.init(frame: frame)
            isUserInteractionEnabled = false
            accessibilityElementsHidden = true
        }
        required init?(coder: NSCoder) { fatalError() }

        // Turned or resized: it has another width to spread over, and another way to fall.
        override func layoutSubviews() {
            super.layoutSubviews()
            if bounds.size != filled { fill() }
        }

        /// How many, of what size and colours; snow and summer's bubbles are round, the rest are scraps and leaves that tumble.
        private var kind: (count: Int, size: CGSize, colors: [UInt32]) {
            switch event {
            case .none: (0, .zero, [0])
            case .spring: (30, CGSize(width: 6, height: 4), [0xff9dbb, 0xffc4d6])
            case .summer: (16, CGSize(width: 5, height: 5), [0x7cc4ff, 0x9ad4f7])
            case .autumn: (24, CGSize(width: 8, height: 6), [0xf08a24, 0xd8433a, 0xffc83d, 0xc9651a])
            case .winter, .christmas: (60, CGSize(width: 3, height: 3), [0x9aa6b8])
            case .lunarNewYear: (34, CGSize(width: 5, height: 4), [0xd8433a, 0xffc83d, 0xd8433a])
            case .dragonBoat: (18, CGSize(width: 10, height: 3), [0x4f9a4a, 0x7dbb5e])
            case .midAutumn: (34, CGSize(width: 4, height: 4), [0xffc83d, 0xf0a030])
            case .halloween: (24, CGSize(width: 7, height: 5), [0xf08a24, 0x6a45a8, 0xc9651a])
            }
        }

        private func fill() {
            layer.sublayers?.forEach { $0.removeFromSuperlayer() }
            filled = bounds.size
            guard filled.width > 0, filled.height > 0 else { return }
            let kind = kind, round = event == .christmas || event == .winter || event == .summer
            for i in 0..<kind.count {
                let seed = Double(i) * 97.31, speed = 20 + Double(i % 5) * 8, piece = CALayer()
                let x = (seed * 7.3).truncatingRemainder(dividingBy: filled.width), r = i % 3 == 0 ? kind.size.width : kind.size.width - 1
                piece.bounds.size = round ? CGSize(width: r, height: r) : kind.size
                piece.cornerRadius = round ? r / 2 : 0
                piece.backgroundColor = UIColor(Color(hex: kind.colors[i % kind.colors.count])).withAlphaComponent(0.7).cgColor
                func loop(_ path: String, _ from: Double, _ to: Double, _ seconds: Double, back: Bool) {
                    let a = CABasicAnimation(keyPath: path)
                    a.fromValue = from; a.toValue = to; a.duration = seconds; a.autoreverses = back; a.repeatCount = .infinity
                    // Each starts partway, so they are spread out from the first moment.
                    a.timeOffset = seed
                    if back { a.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut) }
                    // It drifts slowly: 30 frames a second is smooth, and saves the battery.
                    a.preferredFrameRateRange = CAFrameRateRange(minimum: 15, maximum: 30, preferred: 30)
                    a.isRemovedOnCompletion = false  // goes on after the app comes back from the background
                    piece.add(a, forKey: path)
                }
                // Bubbles go up.
                let up = event == .summer, top = -5.0, bottom = filled.height + 5
                loop("position.y", up ? bottom : top, up ? top : bottom, (filled.height + 10) / speed, back: false)
                loop("position.x", x - 10, x + 10, .pi / 0.7, back: true)
                if !round {
                    loop("transform.rotation.z", 0, 2 * .pi, 2 * .pi / 0.8, back: false)
                    loop("transform.scale.y", 1, 0.35, .pi / 2 / 1.7, back: true)
                }
                layer.addSublayer(piece)
            }
        }
    }
}

/// An event's scene as a still picture, for the picker. A view of its own, so a tap there redraws only what changed.
struct EventPicture: View {
    let event: SeasonEvent
    /// Only so that a new mascot redraws it.
    let mascot: String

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

/// What the scenes are drawn with: pixel art, keyframes, and the mascot in them.
enum Pixels {
    private static let colors: [Character: UInt32] = [
        "k": 0x4a4a52, "e": 0x1f1410, "w": 0xeaf4fb, "s": 0xb7d0ee, "c": 0xf6e3b8,
        "r": 0xd8433a, "R": 0xa82a24, "o": 0xf08a24, "O": 0xc9651a, "y": 0xffc83d, "Y": 0xd99a1e,
        "g": 0x4f9a4a, "G": 0x2f6b35, "d": 0x173f7d, "b": 0x4585e6, "p": 0x6a45a8, "P": 0x432a73, "n": 0x9a5a2a, "t": 0x9aa3b2, "T": 0x6f7889, "i": 0xff9dbb,
    ]
    static let cell: CGFloat = 4

    /// The value at `t` between keyframes (time, value), easing from each to the next.
    static func key(_ t: Double, _ frames: [(Double, Double)]) -> CGFloat {
        guard let next = frames.firstIndex(where: { $0.0 > t }) else { return CGFloat(frames.last!.1) }
        guard next > 0 else { return CGFloat(frames[0].1) }
        let a = frames[next - 1], b = frames[next], p = (t - a.0) / (b.0 - a.0)
        return CGFloat(a.1 + (b.1 - a.1) * p * p * (3 - 2 * p))
    }

    /// Pixel art: a cell for each letter `colors` knows.
    static func cells(_ ctx: GraphicsContext, _ rows: ArraySlice<String>, x: CGFloat, y: CGFloat, cell: CGFloat = cell) {
        for (j, row) in rows.enumerated() {
            // Neighbours of one colour are painted as one box.
            var i = 0, rest = row[...]
            while let ch = rest.first {
                let after = rest.drop { $0 == ch }, n = rest.count - after.count
                if let hex = colors[ch] { box(ctx, x + CGFloat(i) * cell, y + CGFloat(j) * cell, CGFloat(n) * cell + 0.3, cell + 0.3, hex) }
                i += n; rest = after
            }
        }
    }

    /// Art drawn as its left half, made whole.
    static func mirrored(_ half: [String]) -> [String] { half.map { $0 + String($0.reversed()) } }

    static func box(_ ctx: GraphicsContext, _ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ hex: UInt32, opacity: Double = 1) {
        ctx.fill(Path(CGRect(x: x, y: y, width: w, height: h)), with: .color(Color(hex: hex).opacity(opacity)))
    }

    /// A ball of pixels (snow, rice, the moon), shaded on its left and bottom.
    static func ball(_ ctx: GraphicsContext, x: CGFloat, y: CGFloat, r: CGFloat, lit: UInt32 = 0xeaf4fb, shade: UInt32 = 0xb7d0ee) {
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
                       hand: CGPoint? = nil, waving: Bool = false, happy: Bool = false, cool: Bool = false, blink: Bool = false, dress: (GraphicsContext) -> Void = { _ in }) {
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
        if PixelMascot.on {
            PixelMascot.draw(m, eyes: cool ? .cool : blink ? .closed : happy ? .happy : .open(dx: -4), waving: waving, rise: rise, lean: lean, hand: hand)
            m.translateBy(x: lean * 10, y: -rise * 10)
        } else {
            m.translateBy(x: 100 + lean * 6, y: 160)
            m.scaleBy(x: 1 - rise * 0.03, y: 1 + rise * 0.06)
            m.translateBy(x: -100, y: -168)
            // His short arm turns to where the hand would be: down, out, or up.
            BaobaoMark(mood: cool ? .cool : happy ? .happy : .idle, blink: blink, pose: BaobaoPose(armL: hand.map { min(2.2, max(0.2, (150 - $0.y) / 50)) } ?? 0.15, armR: waving ? 1.9 : 0.15)).paint(m)
            m.translateBy(x: 0, y: 8)
        }
        dress(m)
    }
}
