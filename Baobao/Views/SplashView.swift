import SwiftUI

/// The opening, one for each mascot (see `Opening`): it arrives in its own way on the launch screen's bare paper, then flies
/// up to the top bar while the app fades in under it. Keyed at 60 fps with `K`, like the streak card, and played 1.6×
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
            SplashStage(size: geo.size, top: geo.safeAreaInsets.top, dark: scheme == .dark, play: phase == .active, still: reduceMotion, started: started)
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
    let top: CGFloat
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
        let o = v.opening ?? Opening(PixelMascot.look, size: size, top: top, dark: dark, scale: v.traitCollection.displayScale)
        if v.opening == nil {
            v.opening = o
            for p in o.props { v.layer.addSublayer(p.layer) }
            o.place(at: 0)
        }
        guard play, !v.playing else { return }
        v.playing = true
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
/// Baobao leaps out of a steamer; Fangfang falls into place block by block; Gungun rolls into a bamboo; Longlong flies in
/// after its pearl, trailing its long body.
@MainActor private final class Opening {
    struct Spot { var at: CGPoint; var turn = CGAffineTransform.identity; var alpha = 1.0 }
    struct Prop { let layer: CALayer; let spot: (Double) -> Spot }

    static let end = 108.0, still = 80.0, leave = 86.0

    private(set) var props: [Prop] = []
    let hero = CALayer()
    /// The pictures the mascot changes to, and when.
    private(set) var film: [(at: Double, view: () -> UIImage)] = []
    private(set) var taps: [(Double, UIImpactFeedbackGenerator.FeedbackStyle)] = []

    private let c: CGPoint, top: CGFloat, dark: Bool, scale: CGFloat
    /// The mascot's box, and its middle once it has arrived.
    private let box: CGFloat, rest: CGPoint

    private static let io = K.Ease.cubic(0.42, 0, 0.58, 1), out = K.Ease.cubic(0.2, 0.8, 0.4, 1), fall = K.Ease.cubic(0.5, 0, 0.9, 0.5)

    init(_ look: PixelMascot.Look?, size: CGSize, top: CGFloat, dark: Bool, scale: CGFloat) {
        c = CGPoint(x: size.width / 2, y: size.height / 2)
        self.top = top; self.dark = dark; self.scale = scale
        box = look == nil ? 150 : 190
        rest = CGPoint(x: c.x, y: c.y - (look == nil ? 55 : 20))
        hero.bounds = CGRect(x: 0, y: 0, width: box, height: box)
        hero.contentsScale = scale

        let paper = CALayer()
        paper.bounds = CGRect(origin: .zero, size: size)
        paper.backgroundColor = UIColor(Ink.paper).resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)).cgColor
        add(paper) { [c] f in Spot(at: c, alpha: K.track(f, [(90, 1, .linear), (108, 0, .linear)])) }
        switch look {
        case nil: steamer()
        case .fangfang: blocks()
        case .gungun: bamboo()
        case .longlong: pearl()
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
    private func face(_ look: PixelMascot.Look, _ eyes: PixelMascot.Eyes, waving: Bool = false) -> UIImage {
        image(Canvas { [box] ctx, _ in
            ctx.scaleBy(x: box / 200, y: box / 200)
            ctx.clip(to: Path(CGRect(x: 0, y: 0, width: 200, height: 160.5)))
            PixelMascot.draw(ctx, look: look, eyes: eyes, waving: waving)
        }, hero.bounds.size)
    }

    /// The mascot at `from` its resting place, squashed about its feet and turned about its middle; from `leave` it flies to
    /// its spot in the top bar (44 pt, centred in the nav bar), whatever it was doing, and is gone as the app is there.
    private func arrive(_ f: Double, from: CGPoint = .zero, turn: Double = 0, sx: Double = 1, sy: Double = 1, alpha: Double = 1) -> Spot {
        let fly = K.track(f, [(Self.leave, 0, .cubic(0.5, 0, 0.2, 1)), (106, 1, .linear)]), small = 1 - (1 - 44 / box) * fly
        let feet = box * (box == 150 ? 0.5 : 0.3)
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

        hero.contents = image(BaobaoMark(mood: .happy), hero.bounds.size).cgImage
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
            film.append((f, { [unowned self] in image(BaobaoMark(mood: .happy, pose: BaobaoPose(armL: arm, armR: arm, top: knot)), hero.bounds.size, scale: min(2, scale)) }))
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

    // MARK: Fangfang

    /// Its blocks fall like the game's, the bottom row first, and lock together; it opens its eyes and jumps for joy.
    private func blocks() {
        let landed = 54.0, picture = face(.fangfang, .closed).cgImage, side = box / 10, rest = rest, box = box
        shadow(width: 112, y: rest.y + box * 0.3 + 4) { f in (0, 1 + K.track(f, [(60, 0, Self.out), (67, -0.35, Self.io), (74, 0, .linear)]), K.track(f, [(14, 0, .linear), (40, 1, .linear), (86, 1, .linear), (94, 0, .linear)])) }
        for row in 3..<8 {
            for column in 1..<9 where row == 5 || (2...7).contains(column) {
                let l = CALayer()
                l.bounds = CGRect(x: 0, y: 0, width: side, height: side)
                l.contents = picture
                l.contentsRect = CGRect(x: Double(column) / 10, y: Double(row) / 10, width: 0.1, height: 0.1)
                // Only the arms' row is wider than the body. Pairs fall together, each row in an order of its own.
                let start = Double(7 - row) * 7 + Double((column / 2 * 7 + row * 3) % 5) * 2.4
                let home = CGPoint(x: rest.x - box / 2 + (Double(column) + 0.5) * side, y: rest.y - box / 2 + (Double(row) + 0.5) * side)
                add(l) { f in
                    let y = K.track(f, [(start, -rest.y - 120, .cubic(0.4, 0, 0.8, 0.6)), (start + 14, 0, Self.out), (start + 16.5, -5, Self.io), (start + 19, 0, .linear)])
                    return Spot(at: CGPoint(x: home.x, y: home.y + y), alpha: f < landed ? 1 : 0)
                }
            }
        }
        hero.contents = picture
        add(hero) { [unowned self] f in
            let jump = K.track(f, [(60, 0, Self.out), (67, -46, Self.fall), (74, 0, .linear)])
            let sy = K.track(f, [(54, 1, Self.io), (59, 0.84, Self.out), (63, 1.14, Self.io), (70, 1, .linear), (74, 1, Self.out), (77, 0.84, Self.io), (82, 1.04, Self.io), (86, 1, .linear)])
            return arrive(f, from: CGPoint(x: 0, y: jump), sx: 2 - sy, sy: sy, alpha: f < landed ? 0 : 1)
        }
        film = [(56, { [unowned self] in face(.fangfang, .open()) }), (62, { [unowned self] in face(.fangfang, .happy, waving: true) })]
        sparkles(from: 66)
        taps = [(20, .light), (34, .light), (48, .light), (74, .medium)]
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
}

/// The bamboo steamer's basket: woven bands under a rim.
private struct Steamer: View {
    var body: some View {
        ZStack(alignment: .top) {
            RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color(hex: 0xc99a5b)).padding(.top, 6)
            VStack(spacing: 22) {
                Capsule().fill(Color(hex: 0xa9783f)).frame(height: 14)
                Rectangle().fill(Color(hex: 0xb4834a)).frame(height: 7).padding(.horizontal, 4)
                Rectangle().fill(Color(hex: 0xb4834a)).frame(height: 7).padding(.horizontal, 4)
            }
        }
    }
}

/// The steamer's domed lid with its knob.
private struct SteamerLid: View {
    var body: some View {
        ZStack(alignment: .top) {
            Path { p in
                p.move(to: CGPoint(x: 0, y: 50))
                p.addQuadCurve(to: CGPoint(x: 214, y: 50), control: CGPoint(x: 107, y: -8))
                p.closeSubpath()
            }
            .fill(Color(hex: 0xd8ad6f))
            Capsule().fill(Color(hex: 0xb4834a)).frame(width: 34, height: 12).offset(y: 6)
            Capsule().fill(Color(hex: 0xc99a5b)).frame(height: 8).offset(y: 42)
        }
        .frame(width: 214, height: 50)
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
