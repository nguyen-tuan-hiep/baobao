import SwiftUI

/// The opening, one for each mascot (see `Opening`): it arrives in its own way on the launch screen's bare paper, then flies up to the top bar while the app fades in under it. Keyed at 60 fps with `K`, like the streak card, and played 1.6×
/// faster: about a second; tap to skip. Core Animation plays it, so the app can be built under it on the main thread
/// without it stalling.
struct SplashView: View {
    /// Once it is moving: the app is built then, under it.
    var started: () -> Void = {}
    let done: () -> Void
    /// Set once the app is active, i.e. on screen: the system keeps the launch screen up a while after the first
    /// frame, so motion started earlier would play behind it.
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geo in
            SplashStage(size: geo.size, dark: scheme == .dark, play: phase == .active, still: reduceMotion, started: started)
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture { done() }
        .accessibilityHidden(true)
        .task(id: phase == .active) {
            guard phase == .active, SplashStage.frozen == nil else { return }
            try? await Task.sleep(for: .seconds(reduceMotion ? SplashStage.stillFade : SplashStage.hold + SplashStage.length))
            done()
        }
    }
}

/// The opening as layers: every track is sampled once per keyed frame into Core Animation keyframes, which the render
/// server plays on its own.
private struct SplashStage: UIViewRepresentable {
    /// From SwiftUI's layout, so the layers are in place in the very first frame (the view's own bounds come later).
    let size: CGSize
    /// From SwiftUI: the layer isn't in the window yet when it is first built, so its own traits may not be the app's.
    let dark: Bool
    let play: Bool
    let still: Bool
    let started: () -> Void

    /// Reduce motion skips the show and just fades out the frame where the mascot sits there, arrived.
    static let stillFade = 0.45
    /// How much faster than keyed it plays.
    static let speed = 1.6
    /// The launch screen stays up a little after the app turns active (0.15–0.2 s, measured on the simulator, with
    /// or without the app's build running): the motion waits that long, or its start plays unseen behind it.
    static let hold = 0.22
    static var length: Double { Opening.end / 60 / speed }

    /// Screenshot hook: `-splashAt 0.8` holds the motion at that second.
    #if DEBUG
    static let frozen = UserDefaults.standard.object(forKey: "splashAt") == nil ? nil : Optional(UserDefaults.standard.double(forKey: "splashAt"))
    #else
    static let frozen: Double? = nil
    #endif

    final class Stage: UIView {
        var opening: Opening?
        var playing = false
    }

    func makeUIView(context: Context) -> Stage {
        let v = Stage()
        v.isUserInteractionEnabled = false
        return v
    }

    func updateUIView(_ v: Stage, context: Context) {
        guard size.width > 0 else { return }
        // Plain layers fade and grow into any change by default; these are set, not moved.
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        let o = v.opening ?? Opening(.current, size: size, dark: dark, scale: v.traitCollection.displayScale)
        if v.opening == nil {
            v.opening = o
            for p in o.props { v.layer.addSublayer(p.layer) }
            o.place(at: 0)
        }
        guard play, !v.playing else { return }
        v.playing = true
        // Asked of the window, there by now: SwiftUI's inset was 0 here, and the mascot flew past the bar to the screen's edge.
        o.top = v.window?.safeAreaInsets.top ?? 0
        if let frozen = Self.frozen { o.place(at: frozen * 60 * Self.speed) }
        else if still { o.place(at: Opening.still); fadeStill(v) } else { animate(o, in: v) }
        // The app is built in the hold, while the launch screen is still up.
        DispatchQueue.main.async { started() }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Stage, context: Context) -> CGSize? { nil }

    private func animate(_ o: Opening, in v: Stage) {
        let frames = Array(stride(from: 0, through: Opening.end, by: 1))
        let begin = v.layer.convertTime(CACurrentMediaTime(), from: nil) + Self.hold
        func play(_ l: CALayer, _ key: String, _ values: [Any], times: [NSNumber]? = nil, discrete: Bool = false) {
            let a = CAKeyframeAnimation(keyPath: key)
            a.values = values; a.keyTimes = times
            if discrete { a.calculationMode = .discrete }
            a.duration = Self.length; a.beginTime = begin
            a.fillMode = .both; a.isRemovedOnCompletion = false
            l.add(a, forKey: key)
        }
        for p in o.props {
            let spots = frames.map(p.spot)
            play(p.layer, "position", spots.map { NSValue(cgPoint: $0.at) })
            play(p.layer, "transform", spots.map { NSValue(caTransform3D: CATransform3DMakeAffineTransform($0.turn)) })
            play(p.layer, "opacity", spots.map { Float($0.alpha) })
        }
        // The mascot's faces and arms are pictures, drawn after the motion has started so they don't hold it up.
        DispatchQueue.main.async {
            let pics = o.film.compactMap { $0.view().cgImage }
            guard pics.count == o.film.count, let rest = o.hero.contents else { return }
            play(o.hero, "contents", [rest] + pics, times: ([0] + o.film.map(\.at) + [Opening.end]).map { NSNumber(value: $0 / Opening.end) }, discrete: true)
        }
        // shortcut: these wait for the main thread, which is building the app for about the first third of a second,
        // so an early one can come late; play them from the render side if that shows on a phone.
        for (f, weight) in o.taps {
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.hold + f / 60 / Self.speed) { UIImpactFeedbackGenerator(style: weight).impactOccurred() }
        }
    }

    private func fadeStill(_ v: Stage) {
        let a = CAKeyframeAnimation(keyPath: "opacity")
        a.values = [1, 1, 0]; a.keyTimes = [0, 0.15 / Self.stillFade, 1] as [NSNumber]
        a.duration = Self.stillFade; a.fillMode = .both; a.isRemovedOnCompletion = false
        v.layer.add(a, forKey: "fade")
    }
}

/// A mascot's opening: its layers, back to front, and where each is at every keyed frame. All run 0 to `end`; the mascot
/// has arrived by `still`, and from `leave` it flies to the top bar.
/// Baobao leaps out of a steamer; Huhu pounces out of tall grass; Fengfeng rises from its ashes; Miaomiao is the other side of a lucky coin; Xiangxiang rides up on a jet of water; Gungun rolls into a bamboo; Longlong flies in
/// after its pearl, trailing its long body; Jiujiu leaps out of nine foxfires and opens its tails.
@MainActor private final class Opening {
    struct Spot { var at: CGPoint; var turn = CGAffineTransform.identity; var alpha = 1.0 }
    struct Prop { let layer: CALayer; let spot: (Double) -> Spot }

    static let end = 108.0, still = 80.0, leave = 86.0

    private(set) var props: [Prop] = []
    let hero = CALayer()
    /// The pictures the mascot changes to, and when.
    private(set) var film: [(at: Double, view: () -> UIImage)] = []
    private(set) var taps: [(Double, UIImpactFeedbackGenerator.FeedbackStyle)] = []

    private let mascot: Mascot, c: CGPoint, dark: Bool, scale: CGFloat
    /// The safe area's, set before it plays.
    var top: CGFloat = 0
    /// The mascot's box, and its middle once it has arrived.
    private let box: CGFloat, rest: CGPoint

    private static let io = K.Ease.cubic(0.42, 0, 0.58, 1), out = K.Ease.cubic(0.2, 0.8, 0.4, 1), fall = K.Ease.cubic(0.5, 0, 0.9, 0.5)

    init(_ mascot: Mascot, size: CGSize, dark: Bool, scale: CGFloat) {
        c = CGPoint(x: size.width / 2, y: size.height / 2)
        self.mascot = mascot; self.dark = dark; self.scale = scale
        box = mascot.flat != nil ? 150 : 190
        // Baobao sits up in his steamer; the others stand on the ground.
        rest = CGPoint(x: c.x, y: c.y - (mascot == .baobao ? 55 : 20))
        hero.bounds = CGRect(x: 0, y: 0, width: box, height: box)
        hero.contentsScale = scale

        let paper = CALayer()
        paper.bounds = CGRect(origin: .zero, size: size)
        paper.backgroundColor = UIColor(Ink.paper).resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)).cgColor
        add(paper) { [c] f in Spot(at: c, alpha: K.track(f, [(90, 1, .linear), (108, 0, .linear)])) }
        switch mascot {
        case .baobao: steamer()
        case .huhu: prowl()
        case .fengfeng: rebirth()
        case .miaomiao: fortune()
        case .xiangxiang: fountain()
        case .gungun: bamboo()
        case .longlong: pearl()
        case .jiujiu: foxfire()
        }
    }

    func place(at f: Double) {
        for p in props {
            let s = p.spot(f)
            p.layer.position = s.at; p.layer.setAffineTransform(s.turn); p.layer.opacity = Float(s.alpha)
        }
    }

    // MARK: What they share

    private func add(_ layer: CALayer, _ spot: @escaping (Double) -> Spot) {
        layer.contentsScale = scale
        props.append(Prop(layer: layer, spot: spot))
    }

    private func image(_ view: some View, _ size: CGSize, scale: CGFloat? = nil) -> UIImage {
        let r = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        r.scale = scale ?? self.scale
        return r.uiImage ?? UIImage()
    }

    private func picture(_ view: some View, _ width: CGFloat, _ height: CGFloat) -> CALayer {
        let l = CALayer()
        l.bounds = CGRect(x: 0, y: 0, width: width, height: height)
        l.contents = image(view, l.bounds.size).cgImage
        return l
    }

    private func art(_ rows: [String], cell: CGFloat) -> CALayer {
        picture(Canvas { ctx, _ in Pixels.cells(ctx, rows[...], x: 0, y: 0, cell: cell) }, CGFloat(rows[0].count) * cell, CGFloat(rows.count) * cell)
    }

    /// A pixel mascot, without the shadow at its feet: it turns in the air.
    private func face(_ look: Mascot, _ eyes: PixelMascot.Eyes, waving: Bool = false) -> UIImage {
        image(Canvas { [box] ctx, _ in
            ctx.scaleBy(x: box / 200, y: box / 200)
            ctx.clip(to: Path(CGRect(x: 0, y: 0, width: 200, height: 160.5)))
            PixelMascot.draw(ctx, look: look, eyes: eyes, waving: waving, tails: false)
        }, hero.bounds.size)
    }

    /// The mascot at `from` its resting place, squashed about its feet and turned about its middle; from `leave` it flies to
    /// its spot in the top bar (44 pt, centred in the nav bar), whatever it was doing, and is gone as the app is there.
    private func arrive(_ f: Double, from: CGPoint = .zero, turn: Double = 0, sx: Double = 1, sy: Double = 1, alpha: Double = 1) -> Spot {
        let fly = K.track(f, [(Self.leave, 0, .cubic(0.5, 0, 0.2, 1)), (106, 1, .linear)]), small = 1 - (1 - 44 / box) * fly
        let feet = box * (box == 190 ? 0.3 : mascot == .baobao ? 0.5 : 0.34)
        let t = CGAffineTransform(rotationAngle: turn)
            .concatenating(CGAffineTransform(translationX: 0, y: -feet)).concatenating(CGAffineTransform(scaleX: sx, y: sy))
            .concatenating(CGAffineTransform(translationX: 0, y: feet)).concatenating(CGAffineTransform(scaleX: small, y: small))
        return Spot(at: CGPoint(x: rest.x + from.x, y: rest.y + from.y + (top + 23 - rest.y) * fly), turn: t, alpha: alpha * K.track(f, [(102, 1, .linear), (108, 0, .linear)]))
    }

    /// Sparkles as the mascot lands and cheers: the frame each pops, where from its middle, and its size.
    private func sparkles(from start: Double) {
        let star = image(Sparkle().fill(Color(hex: 0xffc800)), CGSize(width: 24, height: 24)).cgImage
        for (late, x, y, size) in [(0, -80, -24, 20), (2, 84, -44, 24), (6, -60, -92, 15), (8, 64, -104, 17), (12, 4, -132, 13)] as [(Double, Double, Double, Double)] {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: size, height: size); l.contents = star
            add(l) { [rest] f in
                let k = min(max((f - start - late) / 18, 0), 1), shown = k > 0 && k < 1
                let s = shown ? K.track(k, [(0, 0, Self.out), (0.35, 1.15, Self.io), (1, 0, .linear)]) : 0
                return Spot(at: CGPoint(x: rest.x + x, y: rest.y + y), turn: CGAffineTransform(rotationAngle: 0.8 * k).scaledBy(x: s, y: s), alpha: shown ? 1 : 0)
            }
        }
    }

    /// The shadow on the ground at `y`; `spot` gives how wide it is and how dark, 0 to 1.
    private func shadow(width: CGFloat, y: CGFloat, _ spot: @escaping (Double) -> (x: Double, wide: Double, alpha: Double)) {
        let l = CAShapeLayer()
        l.bounds = CGRect(x: 0, y: 0, width: width, height: 14)
        l.path = CGPath(ellipseIn: l.bounds, transform: nil)
        l.fillColor = UIColor.black.withAlphaComponent(dark ? 0.3 : 0.08).cgColor
        add(l) { [c] f in let s = spot(f); return Spot(at: CGPoint(x: c.x + s.x, y: y), turn: CGAffineTransform(scaleX: s.wide, y: 1), alpha: s.alpha) }
    }

    // MARK: Baobao

    /// A closed steamer drops onto the table; its lid flies off as Baobao leaps out with a spin, lands back in it with a
    /// squash and cheers; the steamer drops away.
    private func steamer() {
        let io = Self.io, out = Self.out, c = c
        /// Every track at keyed frame `f`.
        struct Pose { var drop, shown, basketY, hop, away: Double }
        func pose(_ f: Double) -> Pose {
            Pose(drop: K.track(f, [(0, -90, .cubic(0.4, 0, 0.9, 0.6)), (12, 0, .linear)]), shown: min(1, f / 5),
                 // It bounces as it lands, kicked up as the lid pops, and squashed as Baobao lands back in it.
                 basketY: K.track(f, [(11, 1, out), (15, 0.9, io), (21, 1, io), (27, 0.9, out), (34, 1.06, io), (40, 0.97, io), (45, 1, .linear),
                                      (63, 1, io), (66, 0.86, out), (72, 1.06, io), (77, 0.98, io), (82, 1, .linear)]),
                 hop: K.track(f, [(26, 0, out), (31, -14, .cubic(0.5, 0, 0.9, 0.5)), (36, 0, out), (39, -4, io), (42, 0, .linear),
                                  (66, 0, out), (71, -6, .cubic(0.5, 0, 0.9, 0.5)), (75, 0, .linear)]),
                 away: K.track(f, [(86, 0, .cubic(0.5, 0, 0.9, 0.5)), (100, 1, .linear)]))
        }
        // Wider as the basket squashes, smaller and fainter while it is in the air, gone with it.
        shadow(width: 196, y: c.y + 86) { f in
            let p = pose(f)
            return (0, (1 + (1 - p.basketY) * 0.6) * (1 + p.hop / 40), min(1, f / 12) * (1 - p.away) * (1 + p.hop / 25))
        }

        // Soft round puffs: pale grey-blue on the white page, so the steam shows; white on the dark one.
        let steam = dark ? UIColor(white: 1, alpha: 0.85) : UIColor(red: 0.84, green: 0.89, blue: 0.92, alpha: 1)
        // The frame each puff starts, its x from the steamer's centre, its size and how far it drifts sideways.
        // A burst as the lid pops, wisps while Baobao is out, a second burst as it lands back in.
        let puffs: [(at: Double, x: Double, size: Double, drift: Double)] = [
            (26, -70, 44, -22), (26, 0, 58, 0), (26, 70, 44, 22), (28, -36, 38, -10), (28, 36, 38, 10), (32, -92, 30, -30), (32, 92, 30, 30),
            (36, -28, 30, -8), (42, 24, 28, 10), (48, -8, 32, -4), (54, 40, 26, 12), (60, -44, 28, -10),
            (64, -86, 36, -26), (64, 86, 36, 26), (66, -50, 28, -12), (66, 50, 28, 12), (72, -18, 26, -6), (78, 28, 24, 8)]
        for q in puffs {
            let l = CAGradientLayer()
            l.type = .radial; l.startPoint = CGPoint(x: 0.5, y: 0.5); l.endPoint = CGPoint(x: 1, y: 1)
            l.colors = [steam.cgColor, steam.withAlphaComponent(steam.cgColor.alpha * 0.7).cgColor, steam.withAlphaComponent(0).cgColor]
            l.locations = [0, 0.45, 1]
            // The soft edge eats a third of the width: a little bigger, so neighbouring puffs run together into a cloud.
            l.bounds = CGRect(x: 0, y: 0, width: q.size * 1.3, height: q.size * 1.3)
            add(l) { f in
                let k = min(max((f - q.at) / 30, 0), 1), rise = K.eased(k, .cubic(0, 0, 0.58, 1)), s = 0.5 + 0.9 * k
                return Spot(at: CGPoint(x: c.x + q.x + q.drift * rise, y: c.y - 6 - (70 + q.size * 0.8) * rise), turn: CGAffineTransform(scaleX: s, y: s),
                            alpha: k <= 0 || k >= 1 ? 0 : 0.95 * (k < 0.2 ? k / 0.2 : (1 - k) / 0.8))
            }
        }

        hero.contents = image(MascotMark(mood: .happy), hero.bounds.size).cgImage
        add(hero) { [unowned self] f in
            let leap = K.track(f, [(26, 87, .cubic(0.15, 0.7, 0.35, 1)), (44, -140, io), (50, -146, .cubic(0.55, 0, 0.95, 0.5)), (64, 0, .linear)])
            let sy = K.track(f, [(26, 1, out), (30, 1.18, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 1.08, out), (66, 0.8, io), (73, 1.06, io), (80, 1, .linear)])
            let sx = K.track(f, [(26, 1, out), (30, 0.88, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 0.94, out), (66, 1.18, io), (73, 0.97, io), (80, 1, .linear)])
            // Shut in the steamer until the lid goes.
            return arrive(f, from: CGPoint(x: 0, y: leap), turn: K.track(f, [(30, 0, .cubic(0.45, 0, 0.25, 1)), (56, 2 * .pi, .linear)]), sx: sx, sy: sy, alpha: f < 24 ? 0 : 1)
        }
        // Its arms and knot: a picture every third keyed frame (about 30 a second). Never looked at long enough to miss
        // the third pixel (as in Film).
        for f in stride(from: 26.0, through: 92, by: 3) {
            let arm = K.track(f, [(26, 0, io), (34, 1.4, io), (54, 1, io), (64, -0.2, out), (72, 0.9, io), (80, 0.5, io), (86, 0.9, io), (92, 0.5, .linear)])
            let knot = K.track(f, [(28, 1, io), (34, 1.25, io), (42, 0.8, io), (50, 1, .linear), (64, 1, io), (69, 0.72, io), (76, 1.12, io), (84, 1, .linear)])
            film.append((f, { [unowned self] in image(MascotMark(mood: .happy, pose: MascotPose(armL: arm, armR: arm, top: knot)), hero.bounds.size, scale: min(2, scale)) }))
        }

        // It hangs from its bottom edge, so it squashes onto the table.
        let basket = picture(Steamer(), 208, 92)
        basket.anchorPoint = CGPoint(x: 0.5, y: 1)
        add(basket) { f in
            let p = pose(f)
            return Spot(at: CGPoint(x: c.x, y: c.y + 86 + 60 * p.away + p.hop + p.drop), turn: CGAffineTransform(scaleX: 1, y: p.basketY), alpha: p.shown * (1 - p.away))
        }
        add(picture(SteamerLid(), 214, 50)) { f in
            let p = pose(f)
            return Spot(at: CGPoint(x: c.x + K.track(f, [(26, 0, .cubic(0.3, 0, 0.6, 1)), (48, 140, .linear)]),
                                    // On the basket's rim until it flies.
                                    y: c.y - 27 + p.drop + (f < 26 ? (1 - p.basketY) * 92 : 0) + K.track(f, [(26, 0, .cubic(0.1, 0.7, 0.3, 1)), (48, -260, .linear)])),
                        turn: CGAffineTransform(rotationAngle: K.track(f, [(26, 0, .cubic(0.2, 0.6, 0.4, 1)), (48, 1.3, .linear)])),
                        alpha: p.shown * K.track(f, [(38, 1, .linear), (48, 0, .linear)]))
        }
        sparkles(from: 64)
        taps = [(26, .light), (64, .medium)]
    }

    // MARK: Huhu

    /// Tall grass grows up; a tiger peeps over it, wiggles as cats do, and pounces out over the top; the grass parts and lies down.
    private func prowl() {
        let rest = rest, ground = rest.y + 51, leapt = 40.0, landed = 62.0, gone = K.Ease.cubic(0.5, 0, 0.9, 0.5)
        shadow(width: 100, y: ground + 3) { f in (0, 1 - K.track(f, [(leapt, 0, Self.out), (51, 0.45, Self.fall), (landed, 0, .linear)]), K.track(f, [(leapt, 0, .linear), (48, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }
        hero.contents = image(MascotMark(mood: .idle), hero.bounds.size).cgImage
        add(hero) { [unowned self] f in
            // Up on its toes to look over, down again, and away.
            let y = K.track(f, [(10, 0, Self.out), (18, -36, Self.io), (32, -36, Self.io), (leapt, -8, Self.out), (51, -150, Self.fall), (landed, 0, .linear)])
            let wiggle = f > 24 && f < leapt ? sin((f - 24) * 1.15) * 5 * sin(.pi * (f - 24) / (leapt - 24)) : 0
            let sy = K.track(f, [(10, 0.7, Self.out), (18, 1.04, Self.io), (23, 1, .linear), (32, 1, Self.io), (leapt, 0.72, Self.out), (45, 1.2, Self.io), (53, 1, Self.fall), (landed - 1, 1.12, Self.out), (landed + 3, 0.78, Self.io), (landed + 10, 1.07, Self.io), (landed + 16, 1, .linear)])
            return arrive(f, from: CGPoint(x: wiggle, y: y), turn: K.track(f, [(leapt, 0, Self.out), (47, -0.16, Self.io), (56, 0.1, Self.io), (landed, 0, .linear)]), sx: 2 - sy, sy: sy, alpha: f < 9 ? 0 : 1)
        }
        for (at, mood, arm, top) in [(26.0, Mood.idle, 0.4, 0.7), (29, .idle, 0.4, 1), (leapt + 1, .happy, 1.5, 1.2), (52, .happy, 2, 1), (landed + 1, .happy, 0.2, 0.8), (landed + 6, .happy, 1.7, 1.1), (landed + 11, .happy, 1.3, 1), (landed + 16, .happy, 1.7, 1.05)] {
            film.append((at, { [unowned self] in image(MascotMark(mood: mood, blink: at == 26, pose: MascotPose(armL: arm, armR: arm, top: top)), hero.bounds.size) }))
        }

        // The grass, in two halves that lean away from each other as it goes through, their feet still on the ground.
        for side in [-1.0, 1.0] {
            let l = picture(Canvas { ctx, _ in
                for row in 0..<3 {
                    for i in 0..<12 {
                        let x = 8 + CGFloat(i) * 10.6 + CGFloat(row * 4), high = [CGFloat(108), 88, 66][row] * (0.62 + 0.38 * (1 - CGFloat(i) / 12)) + CGFloat((i * 7 + row * 5) % 5) * 3
                        let bend = CGFloat((i * 5 + row * 3) % 7) * 3 - 14
                        ctx.fill(Path { p in
                            p.move(to: CGPoint(x: x - 10, y: 120)); p.addQuadCurve(to: CGPoint(x: x + bend, y: 120 - high), control: CGPoint(x: x - 7, y: 120 - high * 0.55))
                            p.addQuadCurve(to: CGPoint(x: x + 10, y: 120), control: CGPoint(x: x + 9, y: 120 - high * 0.45)); p.closeSubpath()
                        }, with: .color(Color(hex: [0x3d8443, 0x5aa84e, 0x7cc46a][row])))
                    }
                }
            }, 150, 120)
            l.anchorPoint = CGPoint(x: 0.2, y: 1)
            add(l) { [c] f in
                let grown = K.track(f, [(0, 0, Self.out), (10, 1.08, Self.io), (15, 1, .linear), (leapt, 1, Self.out), (46, 0.8, gone), (58, 0, .linear)])
                // It stirs where something is moving in it.
                let lean = sin(f * 0.55 + side) * (f < leapt ? 0.05 : 0) + K.track(f, [(leapt - 1, 0, Self.out), (47, 0.8, .linear)])
                return Spot(at: CGPoint(x: c.x + side * 100, y: ground + 8), turn: CGAffineTransform(scaleX: -side, y: max(0.001, grown)).concatenating(CGAffineTransform(a: 1, b: 0, c: -lean * side, d: 1, tx: 0, ty: 0)), alpha: grown > 0.01 ? 1 : 0)
            }
        }
        // Torn blades fly up with it.
        let scrap = picture(Canvas { ctx, _ in ctx.translateBy(x: 14, y: 9); Flat.fallen(ctx, 0x5aa84e) }, 28, 18).contents
        for i in 0..<12 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 20, height: 13); l.contents = scrap
            let a = Double(i) / 11 * 2 - 1, high = 120 + Double(i * 37 % 60)
            add(l) { f in
                let k = min(max((f - leapt) / 36, 0), 1)
                return Spot(at: CGPoint(x: rest.x + a * (50 + 90 * k), y: ground - 50 - high * sin(.pi * min(1, k * 1.15)) + 40 * k), turn: CGAffineTransform(rotationAngle: a * 3 + k * 7 * (i % 2 == 0 ? 1 : -1)), alpha: k <= 0 ? 0 : k > 0.7 ? (1 - k) / 0.3 : 1)
            }
        }
        sparkles(from: landed + 5)
        taps = [(18, .light), (leapt, .medium), (landed, .medium)]
    }

    // MARK: Fengfeng

    /// An ember glows in a heap of ash and bursts into flame; the phoenix rises out of the fire, beats its wings and comes down on the ground, as sparks go up and feathers fall.
    private func rebirth() {
        let rest = rest, ground = rest.y + 51, lit = 16.0, risen = 46.0, landed = 64.0
        shadow(width: 104, y: ground + 3) { f in (0, 0.6 + 0.4 * K.track(f, [(risen, 0, Self.fall), (landed, 1, .linear)]), K.track(f, [(0, 0, .linear), (8, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }

        /// A tongue of fire: red, orange and gold, one in the other. It stands on its foot.
        func flame(_ w: CGFloat, _ h: CGFloat) -> CALayer {
            let l = picture(Canvas { ctx, _ in
                ctx.scaleBy(x: w / 100, y: h / 140)
                for (k, hex) in [(1.0, UInt32(0xf0432f)), (0.72, 0xff8a2a), (0.44, 0xffd34d)] {
                    var c = ctx
                    c.translateBy(x: 50, y: 140); c.scaleBy(x: k, y: k)
                    c.shape("M0 0C-44 0 -56 -40 -36 -70C-32 -58 -26 -54 -20 -56C-28 -92 -8 -118 8 -140C6 -112 20 -104 26 -82C32 -86 34 -92 34 -98C54 -66 52 0 0 0Z", hex)
                }
            }, w, h)
            l.anchorPoint = CGPoint(x: 0.5, y: 1)
            return l
        }
        func burn(_ l: CALayer, x: CGFloat, from start: Double, to end: Double, seed: Double) {
            add(l) { f in
                let k = K.track(f, [(start, 0, Self.out), (start + 12, 1.12, Self.io), (start + 18, 1, .linear), (end, 1, Self.io), (end + 14, 0, .linear)])
                return Spot(at: CGPoint(x: rest.x + x, y: ground + 4), turn: CGAffineTransform(a: max(0.001, k) * (1 + 0.06 * sin(f * 0.9 + seed)), b: 0, c: 0.1 * sin(f * 0.55 + seed), d: max(0.001, k) * (1 + 0.1 * sin(f * 1.1 + seed * 2)), tx: 0, ty: 0), alpha: k > 0.01 ? 1 : 0)
            }
        }
        burn(flame(96, 150), x: -34, from: lit + 3, to: 44, seed: 1)
        burn(flame(96, 160), x: 34, from: lit + 5, to: 46, seed: 3)
        burn(flame(120, 200), x: 0, from: lit, to: 42, seed: 5)

        hero.contents = image(MascotMark(mood: .idle, blink: true), hero.bounds.size).cgImage
        add(hero) { [unowned self] f in
            let grown = K.track(f, [(26, 0.2, Self.out), (risen, 1, .linear)])
            let y = K.track(f, [(26, 20, Self.out), (risen, -84, Self.io), (52, -74, Self.io), (56, -80, Self.fall), (landed, 0, .linear)])
            let sy = K.track(f, [(26, 1.3, Self.io), (risen, 1, .linear), (landed - 1, 1.08, Self.out), (landed + 3, 0.8, Self.io), (landed + 9, 1.06, Self.io), (landed + 15, 1, .linear)])
            return arrive(f, from: CGPoint(x: 0, y: y), sx: grown * (2 - sy), sy: grown * sy, alpha: K.track(f, [(26, 0, .linear), (31, 1, .linear)]))
        }
        for (at, mood, blink, arm, top) in [(36.0, Mood.idle, true, 1.2, 1.2), (42, .happy, false, 2.2, 1.25), (47, .happy, false, 0.9, 0.95), (51, .happy, false, 2.2, 1.2), (55, .happy, false, 0.9, 0.95), (59, .happy, false, 2.0, 1.2), (landed + 1, .idle, true, 0.2, 0.8), (landed + 6, .happy, false, 1.7, 1.15), (landed + 13, .happy, false, 0.9, 1)] {
            film.append((at, { [unowned self] in image(MascotMark(mood: mood, blink: blink, pose: MascotPose(armL: arm, armR: arm, top: top)), hero.bounds.size) }))
        }

        // The fire in front of it, and the ash with its ember.
        burn(flame(64, 84), x: -26, from: lit + 6, to: 48, seed: 2)
        burn(flame(64, 78), x: 28, from: lit + 7, to: 47, seed: 4)
        add(picture(Canvas { ctx, _ in
            for (x, y, rx, ry, hex) in [(70, 34, 62, 13, 0x6d6670), (52, 26, 32, 14, 0x857d88), (86, 24, 32, 16, 0x7a727d), (70, 18, 24, 13, 0x9a929c)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] { ctx.oval(x, y, rx, ry, hex) }
        }, 140, 48)) { f in
            let s = K.track(f, [(0, 0, Self.out), (8, 1.1, Self.io), (12, 1, .linear), (56, 1, Self.io), (landed, 0, .linear)])
            return Spot(at: CGPoint(x: rest.x, y: ground - 12 * s), turn: CGAffineTransform(scaleX: max(0.001, s), y: max(0.001, s)), alpha: s > 0.01 ? 1 : 0)
        }
        add(picture(Canvas { ctx, _ in ctx.dot(20, 20, 18, 0xc93434); ctx.dot(20, 20, 12, 0xff8a2a); ctx.dot(20, 20, 6, 0xffe27a) }, 40, 40)) { f in
            let s = K.track(f, [(6, 0, Self.out), (10, 0.8, Self.io), (13, 0.5, Self.io), (lit + 1, 1.5, .linear), (lit + 6, 0, .linear)])
            return Spot(at: CGPoint(x: rest.x, y: ground - 26), turn: CGAffineTransform(scaleX: max(0.001, s), y: max(0.001, s)), alpha: s > 0.01 ? 1 : 0)
        }

        // Sparks up, then feathers down.
        for i in 0..<18 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 6, height: 6); l.cornerRadius = 3
            l.backgroundColor = UIColor(Color(hex: [0xffd34d, 0xff8a2a, 0xf4573f][i % 3])).cgColor
            let start = lit + 2 + Double(i * 7 % 30), a = Double(i * 53 % 100) / 50 - 1
            add(l) { f in
                let k = min(max((f - start) / 30, 0), 1), s = 1.2 - k
                return Spot(at: CGPoint(x: rest.x + a * (40 + 60 * k) + sin(k * 8 + Double(i)) * 8, y: ground - 40 - 230 * k), turn: CGAffineTransform(scaleX: s, y: s), alpha: k <= 0 || k >= 1 ? 0 : min(1, (1 - k) * 3))
            }
        }
        let feather = [0xffbf33, 0xf4573f].map { (hex: UInt32) in
            picture(Canvas { ctx, _ in ctx.shape("M2 20Q4 4 30 2Q28 20 10 20Z", hex); ctx.line("M2 21L22 8", 0xfff0d6, 1.5) }, 32, 24).contents
        }
        for i in 0..<10 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 24, height: 18); l.contents = feather[i % 2]
            let start = risen + Double(i * 3 % 8), a = (Double(i) + 0.5) / 5 - 1
            add(l) { f in
                let k = min(max((f - start) / 44, 0), 1)
                return Spot(at: CGPoint(x: rest.x + a * (50 + 90 * k) + sin(k * 9 + Double(i)) * 12, y: rest.y - 90 - 40 * sin(.pi * min(1, k * 2.5)) + 170 * k * k), turn: CGAffineTransform(rotationAngle: sin(k * 8 + Double(i)) * 0.9), alpha: k <= 0 || k >= 1 ? 0 : min(1, (1 - k) * 4))
            }
        }
        sparkles(from: landed + 4)
        taps = [(lit, .light), (risen - 8, .medium), (landed, .medium)]
    }

    // MARK: Miaomiao

    /// A great gold coin drops in spinning and bounces; as it spins its fastest it turns out to be the cat, which beckons as small coins rain down.
    private func fortune() {
        let rest = rest, ground = rest.y + 51, met = 46.0, turns = 7 * Double.pi
        shadow(width: 104, y: ground + 3) { f in (0, 1, K.track(f, [(4, 0, .linear), (14, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }
        /// How far round it has spun: ever faster, then settling with the cat to the front.
        func spin(_ f: Double) -> Double { K.track(f, [(0, 0, .linear), (12, 0.14, .cubic(0.45, 0, 0.8, 0.7)), (met, 0.79, .cubic(0.2, 0.4, 0.4, 1)), (64, 1, .linear)]) * turns }

        func money(_ side: CGFloat, written: Bool) -> CALayer {
            picture(Canvas { ctx, _ in
                ctx.scaleBy(x: side / 100, y: side / 100)
                ctx.dot(50, 50, 50, 0xc98410); ctx.dot(50, 50, 46, 0xffc83d); ctx.stroke(Path(ellipseIn: CGRect(x: 10, y: 10, width: 80, height: 80)), with: .color(Color(hex: 0xe0a100)), lineWidth: 3)
                ctx.box(36, 36, 28, 28, 4, 0xc98410); ctx.box(40, 40, 20, 20, 2, 0x8a5a12)
                if written { for (s, x, y) in [("招", 50, 23), ("财", 50, 77), ("进", 77, 50), ("宝", 23, 50)] as [(String, CGFloat, CGFloat)] { Pixels.han(ctx, s, x: x, y: y, size: 21, 0x8a5a12) } }
            }, side, side)
        }
        add(money(118, written: true)) { f in
            let y = K.track(f, [(0, -rest.y - 80, Self.fall), (12, 0, Self.out), (20, -44, Self.fall), (28, 0, Self.out), (32, -10, Self.fall), (36, 0, .linear)]), a = cos(spin(f))
            return Spot(at: CGPoint(x: rest.x, y: ground - 59 + y), turn: CGAffineTransform(scaleX: max(0.05, abs(a)), y: 1), alpha: f < met || (a > 0 && f < 63) ? 1 : 0)
        }
        hero.contents = image(MascotMark(mood: .happy), hero.bounds.size).cgImage
        add(hero) { [unowned self] f in
            // The other face of the coin, once it goes fast enough: it shows when that side is to the front.
            let a = cos(spin(f) - turns), front = f >= met && (a > 0 || f > 63)
            let sy = K.track(f, [(62, 1, Self.out), (66, 0.86, Self.io), (72, 1.07, Self.io), (79, 1, .linear)])
            return arrive(f, sx: max(0.05, abs(a)) * (2 - sy), sy: sy, alpha: front ? 1 : 0)
        }
        // Its paw goes up and down, as the shop's does.
        for (i, at) in stride(from: met + 2, through: 90, by: 4).enumerated() {
            let paw = [1.5, 2.0, 2.2, 2.0][i % 4]
            film.append((at, { [unowned self] in image(MascotMark(mood: .happy, pose: MascotPose(armL: 0.15, armR: paw, top: 1 + 0.05 * sin(at))), hero.bounds.size) }))
        }
        let small = money(26, written: false).contents
        for i in 0..<16 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 24, height: 24); l.contents = small
            let a = (Double(i) + 0.5) / 8 - 1, start = met + 4 + Double(i * 5 % 9), top = 90 + Double(i * 41 % 70)
            add(l) { f in
                // Up out of the spin and down past the ground.
                let k = min(max((f - start) / 34, 0), 1)
                return Spot(at: CGPoint(x: rest.x + a * (40 + 120 * k), y: rest.y - top * 4 * k * (1 - k) + 130 * k * k), turn: CGAffineTransform(rotationAngle: a * 2 * k).scaledBy(x: max(0.12, abs(cos(k * 13 + Double(i)))), y: 1), alpha: k <= 0 ? 0 : min(1, (1 - k) * 4))
            }
        }
        sparkles(from: 62)
        taps = [(12, .medium), (28, .light), (62, .medium)]
    }

    // MARK: Xiangxiang

    /// A puddle bubbles, and a jet of water throws the elephant up; it rides there, swaying, till the jet gives out, and lands with a splash.
    private func fountain() {
        let rest = rest, ground = rest.y + box * 0.3, burst = 14.0, out = 50.0, landed = 63.0, high = 170.0, cell: CGFloat = 8
        /// How high the jet stands, 0 to 1.
        func jet(_ f: Double) -> Double { K.track(f, [(burst, 0, Self.out), (28, 1.06, Self.io), (34, 1, .linear), (out, 1, Self.fall), (landed, 0, .linear)]) + (f > 28 && f < out ? sin(f * 0.6) * 0.03 : 0) }
        func water(_ rows: Int, _ columns: Int, _ hex: @escaping (Int, Int) -> UInt32?) -> CALayer {
            picture(Canvas { ctx, _ in
                for y in 0..<rows { for x in 0..<columns { if let c = hex(x, y) { ctx.fill(Path(CGRect(x: CGFloat(x) * cell, y: CGFloat(y) * cell, width: cell + 0.3, height: cell + 0.3)), with: .color(Color(hex: c))) } } }
            }, CGFloat(columns) * cell, CGFloat(rows) * cell)
        }
        // The puddle, which goes as the mascot flies off.
        add(water(2, 22) { x, y in y == 0 ? (3..<19).contains(x) ? (x % 7 == 4 ? 0xe6f4ff : 0x9ad8ff) : nil : (0..<22).contains(x) ? 0x6cc0f7 : nil }) { [c] f in
            Spot(at: CGPoint(x: c.x, y: ground + 4), turn: CGAffineTransform(scaleX: K.track(f, [(0, 0.1, Self.out), (10, 0.7, Self.io), (burst + 6, 0.85, .linear), (landed - 1, 0.85, Self.out), (landed + 5, 1.1, Self.io), (landed + 12, 1, .linear)]), y: 1),
                 alpha: K.track(f, [(0, 0, .linear), (4, 1, .linear), (86, 1, .linear), (94, 0, .linear)]))
        }
        let column = water(22, 7) { x, y in x == 0 || x == 6 ? 0x6cc0f7 : (x * 5 + y * 3) % 11 < 2 ? 0xffffff : (x * 3 + y) % 5 < 2 ? 0xc4e8ff : 0x9ad8ff }
        column.anchorPoint = CGPoint(x: 0.5, y: 1)
        add(column) { [c] f in
            let k = jet(f)
            return Spot(at: CGPoint(x: c.x, y: ground + 2), turn: CGAffineTransform(scaleX: 1 + 0.06 * sin(f * 0.9), y: max(0.001, k)), alpha: k > 0.01 ? 1 : 0)
        }

        hero.contents = face(.xiangxiang, .closed).cgImage
        add(hero) { [unowned self] f in
            let k = jet(f), grown = K.track(f, [(burst, 0.2, Self.out), (24, 1, .linear)])
            let sway = K.track(f, [(26, 0, .linear), (32, 1, .linear), (out, 1, .linear), (landed - 3, 0, .linear)]) * sin((f - 26) * 0.32)
            let sy = K.track(f, [(burst, 1.2, Self.io), (30, 1, .linear), (out, 1, Self.io), (landed - 1, 1.12, Self.out), (landed + 3, 0.8, Self.io), (landed + 10, 1.06, Self.io), (landed + 16, 1, .linear)])
            return arrive(f, from: CGPoint(x: sway * 5, y: -high * k), turn: sway * 0.13, sx: (2 - sy) * grown, sy: sy * grown, alpha: f < burst + 1 ? 0 : 1)
        }
        film = [(24, { [unowned self] in face(.xiangxiang, .open()) }), (32, { [unowned self] in face(.xiangxiang, .happy, waving: true) }), (out + 1, { [unowned self] in face(.xiangxiang, .open(dy: 4)) }),
                (landed + 1, { [unowned self] in face(.xiangxiang, .closed) }), (landed + 7, { [unowned self] in face(.xiangxiang, .happy, waving: true) })]

        // Foam where it sits, over its feet.
        add(water(3, 14) { x, y in [2...11, 0...13, 1...12][y].contains(x) ? y == 2 ? 0xc4e8ff : (x + y) % 5 == 3 ? 0xe6f4ff : 0xffffff : nil }) { [c] f in
            let k = jet(f)
            return Spot(at: CGPoint(x: c.x, y: ground - high * k + 4), turn: CGAffineTransform(scaleX: 0.92 + 0.08 * sin(f * 0.8), y: 1), alpha: K.track(f, [(burst, 0, .linear), (burst + 3, 1, .linear), (landed - 6, 1, .linear), (landed, 0, .linear)]))
        }
        // Drops: falling away from the top while the jet stands, and thrown up as it lands.
        func drop(_ size: CGFloat, _ hex: UInt32, _ spot: @escaping (Double) -> Spot) {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: size, height: size); l.backgroundColor = UIColor(Color(hex: hex)).cgColor
            add(l, spot)
        }
        for i in 0..<16 {
            let side: Double = i % 2 == 0 ? -1 : 1, far = 34 + Double(i * 29 % 52), first = 20 + Double(i * 7 % 18), lasts = 18.0
            drop([6, 8, 10][i % 3], [0x9ad8ff, 0x6cc0f7, 0xc4e8ff][i % 3]) { [c] f in
                // Twice round, if the jet is still up.
                let n = f < first + lasts ? 0.0 : 1, p = (f - first - n * lasts) / lasts, from = first + n * lasts
                guard p > 0, p < 1, from < out - 4 else { return Spot(at: c, alpha: 0) }
                let top = high * jet(from)
                return Spot(at: CGPoint(x: c.x + side * (30 + far * p), y: ground - top - 34 * sin(.pi * min(1, p * 1.6)) * (p < 0.625 ? 1 : 0) + top * pow(max(0, p - 0.2) / 0.8, 2)), alpha: p > 0.9 ? (1 - p) * 10 : 1)
            }
            drop([8, 6, 10][i % 3], [0x9ad8ff, 0x6cc0f7, 0xc4e8ff][i % 3]) { [c] f in
                let p = (f - landed) / (16 + Double(i % 4) * 3)
                guard p > 0, p < 1 else { return Spot(at: c, alpha: 0) }
                return Spot(at: CGPoint(x: c.x + side * (40 + (far + 10) * p), y: ground - (40 + Double(i * 23 % 60)) * sin(.pi * p)), alpha: p > 0.8 ? (1 - p) * 5 : 1)
            }
        }
        sparkles(from: landed + 6)
        taps = [(burst, .medium), (30, .light), (landed, .medium)]
    }

    // MARK: Gungun

    /// It rolls in head over heels, runs into the bamboo and bounces back to sit down, dizzy, under the falling leaves.
    private func bamboo() {
        let rest = rest, box = box, ground = rest.y + box * 0.3, hit = 40.0, gone = K.Ease.cubic(0.5, 0, 0.9, 0.5)
        let left = -c.x - 80
        func x(_ f: Double) -> Double { K.track(f, [(6, left, .cubic(0.3, 0.3, 0.7, 0.9)), (hit, 34, .cubic(0.1, 0.6, 0.4, 1)), (58, 0, .linear)]) }
        // Stalks, up out of the ground: the last is the one it hits.
        for (at, tall, cell, start) in [(-146.0, 22, 5.0, 4.0), (158, 26, 5, 6), (122, 30, 6.5, 0)] {
            let l = art((0..<tall).map { row in
                let leaf = ["..ggg....", ".gggg....", "...gg....", ".........", "....ggg..", "....gggg."]
                let stem = row % 6 == 5 ? "GGG" : "ygg"
                return row < 12 ? String(leaf[row % 6].prefix(3)) + stem + String(leaf[row % 6].suffix(3)) : "..." + stem + "..."
            }, cell: cell)
            l.anchorPoint = CGPoint(x: 0.5, y: 1)
            let struck = at == 122 ? 0.13 : 0
            add(l) { [c] f in
                let grown = K.track(f, [(start, 0, Self.out), (start + 14, 1.06, Self.io), (start + 20, 1, .linear), (86, 1, gone), (98, 0, .linear)])
                let since = f - hit, sway = since > 0 ? sin(since * 0.42) * struck * exp(-since / 16) : 0
                return Spot(at: CGPoint(x: c.x + at, y: ground + 2), turn: CGAffineTransform(scaleX: 1, y: max(0.001, grown)).concatenating(CGAffineTransform(rotationAngle: sway)), alpha: grown > 0 ? 1 : 0)
            }
        }
        shadow(width: 116, y: ground + 4) { f in (x(f), 1, K.track(f, [(6, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }

        hero.contents = face(.gungun, .closed).cgImage
        add(hero) { [unowned self] f in
            // As far round as it has rolled, and lifted as its corners pass under it.
            let turn = x(f) / 54, up = 46 * (abs(cos(turn)) + abs(sin(turn)) - 1)
            let dizzy = f > 58 && f < 86 ? sin((f - 58) * 0.5) * 0.16 * (1 - (f - 58) / 28) : 0
            let sy = K.track(f, [(hit - 1, 1, Self.out), (hit + 2, 1.08, Self.io), (hit + 8, 1, .linear), (56, 1, Self.out), (60, 0.88, Self.io), (67, 1.03, Self.io), (72, 1, .linear)])
            return arrive(f, from: CGPoint(x: x(f), y: -up), turn: turn + dizzy, sx: 2 - sy, sy: sy)
        }
        film = [(58, { [unowned self] in face(.gungun, .star) }), (72, { [unowned self] in face(.gungun, .happy, waving: true) })]

        let leaves = art(["..gg", ".ggG", "ggG.", "gG.."], cell: 4).contents
        for i in 0..<12 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 16, height: 16); l.contents = leaves
            let from = Double(i * 37 % 110) - 30, start = hit + Double(i * 5 % 13), swing = Double(i)
            add(l) { [c] f in
                let k = min(max((f - start) / 44, 0), 1)
                return Spot(at: CGPoint(x: c.x + 100 - from * 1.6 * k - 60 * k + sin(k * 9 + swing) * 14, y: ground - 190 + Double(i * 23 % 50) + 185 * k),
                            turn: CGAffineTransform(rotationAngle: sin(k * 9 + swing) * 0.9 + swing), alpha: k <= 0 ? 0 : k > 0.8 ? (1 - k) * 5 : 1)
            }
        }
        taps = [(hit, .medium), (58, .light)]
    }

    // MARK: Longlong

    /// It flies in after its pearl, once around and into the middle, its long body following on the same path; the clouds
    /// come up to meet it.
    private func pearl() {
        let rest = rest, box = box, arrived = 62.0, outside = hypot(c.x, c.y) + 100
        func radius(_ f: Double) -> Double { K.track(f, [(0, outside, .cubic(0.2, 0.5, 0.6, 1)), (26, 120, Self.io), (44, 108, .cubic(0.4, 0, 0.4, 1)), (arrived, 0, .linear)]) }
        func path(_ f: Double) -> CGPoint {
            let a = K.track(f, [(0, 2.5, .cubic(0.3, 0.2, 0.5, 1)), (arrived, 2.5 + 3 * .pi, .linear)]), r = radius(f)
            return CGPoint(x: cos(a) * r, y: sin(a) * r * 0.9)
        }
        // How far it has flown by each frame.
        var flown = [0.0]
        for i in 0..<Int(Self.end) {
            let a = path(Double(i)), b = path(Double(i + 1))
            flown.append(flown[i] + hypot(b.x - a.x, b.y - a.y))
        }
        /// The frame the head was where the body is now, `back` points behind it; no more than `late` frames ago, so the body
        /// is drawn in once the head has stopped.
        func passed(_ f: Double, back: Double, late: Double) -> Double {
            let to = flown[Int(f)] - back
            guard to > 0, let i = flown.firstIndex(where: { $0 >= to }) else { return max(0, f - late) }
            let step = max(0.001, flown[i] - flown[i - 1]), then = Double(i) - (flown[i] - to) / step
            return max(f - late, then)
        }
        let cloud = ["......wwww..........", "....wwwwwwww..www...", "..wwwwwwwwwwwwwwww..", ".wwwwwwwwwwwwwwwwwww", "wwwwwwwwwwwwwwwwwwww", ".ssssssssssssssssss."]
        func clouds(_ list: [(x: Double, y: Double, cell: CGFloat, late: Double)]) {
            for q in list {
                add(art(cloud, cell: q.cell)) { f in
                    let k = K.track(f, [(q.late, 0, Self.out), (q.late + 20, 1, .linear), (86, 1, .cubic(0.5, 0, 0.9, 0.5)), (100, 0, .linear)])
                    return Spot(at: CGPoint(x: rest.x + q.x + sin(f * 0.05 + q.x) * 5, y: rest.y + q.y + (1 - k) * 90), alpha: k)
                }
            }
        }
        clouds([(-112, 34, 5, 4), (118, 12, 4.4, 10)])

        // Its body, from the tail up: a gold back, a cream belly, smaller toward the tail; drawn in as it arrives.
        let scales = picture(Canvas { ctx, _ in
            for (x, y, w, h, hex) in [(14, 0, 16, 8, 0xf0742e), (4, 6, 36, 34, 0x43b581), (0, 14, 44, 20, 0x329a6b), (10, 30, 24, 10, 0xf6e3b8)] as [(CGFloat, CGFloat, CGFloat, CGFloat, UInt32)] { Pixels.box(ctx, x, y, w, h, hex) }
        }, 44, 44).contents
        for i in (1...22).reversed() {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 44, height: 44); l.contents = scales
            let late = Double(i) * 1.15, size = 1.25 - Double(i) * 0.036, back = Double(i) * 27 - Double(i * i) * 0.35
            add(l) { f in
                let then = passed(f, back: back, late: late), p = path(then), s = size * min(1, radius(then) / 70)
                return Spot(at: CGPoint(x: rest.x + p.x, y: rest.y + p.y + 8), turn: CGAffineTransform(scaleX: s, y: s), alpha: s > 0.02 ? 1 : 0)
            }
        }
        hero.contents = face(.longlong, .open()).cgImage
        add(hero) { [unowned self] f in
            let p = path(f), way = min(0.4, max(-0.4, (path(f + 1).x - p.x) * 0.035))
            let sy = K.track(f, [(arrived - 4, 1, Self.out), (arrived + 3, 0.84, Self.io), (arrived + 10, 1.06, Self.io), (arrived + 17, 1, .linear)])
            let near = K.track(f, [(0, 0.72, Self.io), (arrived, 1, .linear)])
            return arrive(f, from: p, turn: way, sx: (2 - sy) * near, sy: sy * near)
        }
        film = [(arrived, { [unowned self] in face(.longlong, .happy, waving: true) })]
        clouds([(-6, box * 0.3 + 16, 8, 14)])

        // The pearl keeps just ahead, then hangs over its head and shines.
        let gem = CAGradientLayer()
        gem.type = .radial; gem.startPoint = CGPoint(x: 0.5, y: 0.5); gem.endPoint = CGPoint(x: 1, y: 1)
        gem.colors = [UIColor(Color(hex: 0xffffff)), UIColor(Color(hex: 0xffe08a)), UIColor(Color(hex: 0xffc83d)), UIColor(Color(hex: 0xffc83d)).withAlphaComponent(0.3), UIColor(Color(hex: 0xffc83d)).withAlphaComponent(0)].map(\.cgColor)
        gem.locations = [0, 0.3, 0.55, 0.58, 1]
        gem.bounds = CGRect(x: 0, y: 0, width: 58, height: 58)
        add(gem) { f in
            let ahead = path(min(f + 9, 48)), k = K.track(f, [(39, 0, Self.io), (arrived + 2, 1, .linear)])
            let s = 0.9 + K.track(f, [(arrived + 2, 0, Self.out), (arrived + 7, 0.5, Self.io), (arrived + 16, 0.1, .linear)])
            // Up out of the way while the head comes round under it.
            let up = K.track(f, [(34, 0, Self.io), (44, 75, .linear), (54, 75, Self.io), (arrived + 2, 0, .linear)])
            let y = rest.y + ahead.y * (1 - k) - box * 0.48 * k - up
            return Spot(at: CGPoint(x: rest.x + ahead.x * (1 - k), y: y), turn: CGAffineTransform(scaleX: s, y: s), alpha: K.track(f, [(84, 1, .linear), (92, 0, .linear)]))
        }
        sparkles(from: arrived + 3)
        taps = [(arrived, .medium)]
    }

    // MARK: Jiujiu

    /// Nine foxfires light up in a ring, one by one, and whirl together; the fox leaps out of the flash, and its tails open
    /// like a fan, the middle one first.
    private func foxfire() {
        let rest = rest, box = box, met = 42.0, landed = 60.0
        shadow(width: 116, y: rest.y + box * 0.3 + 4) { f in (0, 1, K.track(f, [(50, 0, .linear), (landed, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }

        /// The fox about its middle, which the tails share.
        func fox(_ f: Double) -> Spot {
            let sy = K.track(f, [(50, 1.12, Self.fall), (landed - 1, 1.1, Self.out), (landed + 3, 0.82, Self.io), (landed + 10, 1.06, Self.io), (landed + 16, 1, .linear)])
            let grown = K.track(f, [(met, 0, Self.out), (met + 10, 1, .linear)])
            return arrive(f, from: CGPoint(x: 0, y: K.track(f, [(met, 0, Self.out), (51, -70, Self.fall), (landed, 0, .linear)])),
                          turn: K.track(f, [(met, -2 * .pi, Self.out), (landed - 4, 0, .linear)]), sx: (2 - sy) * max(0.001, grown), sy: sy * max(0.001, grown), alpha: f < met ? 0 : 1)
        }
        for i in PixelMascot.tailOrder {
            let l = picture(Canvas { ctx, _ in
                ctx.scaleBy(x: box / 200, y: box / 200)
                PixelMascot.tail(ctx, i)
            }, box, box)
            // Shut, they stand together behind its back; they turn about where they grow from.
            let late = landed + 2 + Double(abs(i - 4)) * 2.2, root = box * 0.13, a = PixelMascot.tailAngle(i)
            add(l) { f in
                let open = K.track(f, [(late, 0, Self.out), (late + 7, 1.12, Self.io), (late + 13, 1, .linear)]), size = 0.55 + 0.45 * min(1, open)
                var s = fox(f)
                s.turn = CGAffineTransform(translationX: 0, y: -root).concatenating(CGAffineTransform(scaleX: size, y: size)).concatenating(CGAffineTransform(rotationAngle: a * (open - 1)))
                    .concatenating(CGAffineTransform(translationX: 0, y: root)).concatenating(s.turn)
                return s
            }
        }
        hero.contents = face(.jiujiu, .closed).cgImage
        add(hero) { f in fox(f) }
        film = [(landed - 6, { [unowned self] in face(.jiujiu, .open()) }), (landed + 8, { [unowned self] in face(.jiujiu, .happy, waving: true) })]

        // The flash they meet in.
        let flash = CAGradientLayer()
        flash.type = .radial; flash.startPoint = CGPoint(x: 0.5, y: 0.5); flash.endPoint = CGPoint(x: 1, y: 1)
        flash.colors = [UIColor(Color(hex: 0xfff3e2)), UIColor(Color(hex: 0xffc3dc)), UIColor(Color(hex: 0xb397fb)).withAlphaComponent(0.6), UIColor(Color(hex: 0xb397fb)).withAlphaComponent(0)].map(\.cgColor)
        flash.locations = [0, 0.3, 0.6, 1]
        flash.bounds = CGRect(x: 0, y: 0, width: 260, height: 260)
        add(flash) { f in
            let s = K.track(f, [(met - 10, 0.05, .cubic(0.5, 0, 0.9, 0.5)), (met, 0.7, Self.out), (met + 10, 1.5, .linear)])
            return Spot(at: rest, turn: CGAffineTransform(scaleX: s, y: s), alpha: K.track(f, [(met - 10, 0, .linear), (met, 1, .linear), (met + 12, 0, .linear)]))
        }

        let fire = ["....v....", "....vv...", "...vvv...", "..vvpvv.v", "v.vpppvvv", "vvvppppvv", "vvppccppv", "vvpccccpv", ".vppccpv.", "..vvvvv.."]
        let flame = picture(Canvas { ctx, _ in
            for (j, row) in fire.enumerated() {
                for (n, ch) in row.enumerated() where ch != "." { Pixels.box(ctx, CGFloat(n) * 4, CGFloat(j) * 4, 4.3, 4.3, ch == "v" ? 0x9a7bf0 : ch == "p" ? 0xff9ec4 : 0xfff3e2) }
            }
        }, 36, 40).contents
        for i in 0..<9 {
            let l = CALayer(); l.bounds = CGRect(x: 0, y: 0, width: 36, height: 40); l.contents = flame
            let lit = Double(i) * 2.2
            add(l) { f in
                let a = Double(i) * 2 * .pi / 9 - .pi / 2 + K.track(f, [(8, 0, .cubic(0.6, 0, 0.9, 0.6)), (met, 3 * .pi, .linear)])
                let r = K.track(f, [(0, 104, .linear), (22, 112, .cubic(0.6, 0, 0.8, 0.5)), (met, 0, .linear)])
                let s = K.track(f, [(lit, 0, Self.out), (lit + 5, 1.3, Self.io), (lit + 9, 1, .linear), (30, 1, .linear), (met, 0.6, .linear)])
                // It licks up and down as it burns.
                return Spot(at: CGPoint(x: rest.x + cos(a) * r, y: rest.y + sin(a) * r), turn: CGAffineTransform(scaleX: s, y: s * (1 + 0.14 * sin(f * 1.1 + Double(i) * 2))), alpha: s > 0 && f < met ? 1 : 0)
            }
        }
        sparkles(from: landed + 6)
        taps = [(0, .light), (11, .light), (met, .medium), (landed, .medium)]
    }
}

/// The bamboo steamer's basket: woven bands under a rim.
private struct Steamer: View {
    var body: some View {
        Canvas { ctx, _ in
            // Bamboo slats, in the shade along the right, between a dark rim and two bands.
            let basket = Path(roundedRect: CGRect(x: 0, y: 6, width: 208, height: 86), cornerRadius: 22, style: .continuous)
            Flat.shaded(ctx, basket, 0xd6a765, 0xbd8a49, dx: 16, dy: 0)
            var c = ctx
            c.clip(to: basket)
            for x in stride(from: CGFloat(26), to: 208, by: 26) { c.line("M\(x) 14V92", 0xc4924f, 2) }
            for y in [CGFloat(36), 66] { c.box(0, y, 208, 9, 0, 0xb07c40); c.box(0, y, 208, 3, 0, 0xc08d4e) }
            ctx.box(0, 0, 208, 14, 7, 0x9a6a35)
        }
    }
}

/// The steamer's domed lid with its knob.
private struct SteamerLid: View {
    var body: some View {
        Canvas { ctx, _ in
            ctx.box(90, 9, 34, 15, 7, 0x9a6a35); ctx.box(90, 9, 34, 9, 4.5, 0xb4834a)
            let dome = SVGPath.cached("M6 47Q107 -5 208 47Z")
            Flat.shaded(ctx, dome, 0xe6c086, 0xcf9f5c, dx: 12, dy: 0)
            // Woven: strips from the knob down to the edge.
            var c = ctx
            c.clip(to: dome)
            c.line("M94 20Q62 27 44 50M102 20Q84 32 78 50M112 20Q130 32 136 50M120 20Q152 27 170 50", 0xcf9f5c, 2.5)
            ctx.box(0, 42, 214, 8, 4, 0xc08d4e)
        }
    }
}

/// The icon's four-point sparkle.
struct Sparkle: Shape {
    func path(in r: CGRect) -> Path {
        let c = CGPoint(x: r.midX, y: r.midY), w = r.width / 2, h = r.height / 2, k = 0.18
        var p = Path()
        p.move(to: CGPoint(x: c.x, y: c.y - h))
        p.addQuadCurve(to: CGPoint(x: c.x + w, y: c.y), control: CGPoint(x: c.x + w * k, y: c.y - h * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y + h), control: CGPoint(x: c.x + w * k, y: c.y + h * k))
        p.addQuadCurve(to: CGPoint(x: c.x - w, y: c.y), control: CGPoint(x: c.x - w * k, y: c.y + h * k))
        p.addQuadCurve(to: CGPoint(x: c.x, y: c.y - h), control: CGPoint(x: c.x - w * k, y: c.y - h * k))
        return p
    }
}
