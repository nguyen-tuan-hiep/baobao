import SwiftUI

/// The opening: the launch screen's closed steamer (LaunchSteamer, a crop of frame 0) sits on the paper, its lid
/// flies off as Baobao leaps out with a spin, lands back in the steamer with a squash and cheers; the steamer drops
/// away and Baobao flies up to its spot in the top bar while the app fades in under it. Keyed at 60 fps with `K`,
/// like the streak card, from frame 24 (a rattle before it is skipped) and played 1.6× faster: under a second; tap
/// to skip. Core Animation plays it, so the app can be built under it on the main thread without it stalling.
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
            try? await Task.sleep(for: .seconds(reduceMotion ? SplashStage.stillFade : SplashStage.seconds))
            done()
        }
    }
}

/// The splash as layers: every track is sampled once per keyed frame into Core Animation keyframes, which the render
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

    /// The last frame; reduce motion skips the leap and just fades Baobao sitting in the steamer.
    static let end = 108.0, stillAt = 80.0, stillFade = 0.45
    /// The keyed frame it opens on (the lid about to fly) and how much faster than keyed it plays.
    static let from = 24.0, speed = 1.6
    /// The launch screen stays up a little after the app turns active (0.15–0.2 s, measured on the simulator, with
    /// or without the app's build running): the motion waits that long, or its start plays unseen behind it.
    static let hold = 0.22
    static var seconds: Double { hold + (end - from) / 60 / speed }

    /// Steam: the frame each puff starts, its x from the steamer's centre, its size and how far it drifts sideways.
    /// A burst as the lid pops, wisps while Baobao is out, a second burst as it lands back in.
    private static let puffs: [(at: Double, x: Double, size: Double, drift: Double)] = [
        (26, -70, 44, -22), (26, 0, 58, 0), (26, 70, 44, 22), (28, -36, 38, -10), (28, 36, 38, 10), (32, -92, 30, -30), (32, 92, 30, 30),
        (36, -28, 30, -8), (42, 24, 28, 10), (48, -8, 32, -4), (54, 40, 26, 12), (60, -44, 28, -10),
        (64, -86, 36, -26), (64, 86, 36, 26), (66, -50, 28, -12), (66, 50, 28, 12), (72, -18, 26, -6), (78, 28, 24, 8)]
    /// Sparkles as Baobao lands and cheers: the frame each pops, where from Baobao's centre, and its size.
    private static let sparkles: [(at: Double, x: Double, y: Double, size: Double)] = [
        (64, -80, -24, 20), (66, 84, -44, 24), (70, -60, -92, 15), (72, 64, -104, 17), (76, 4, -132, 13)]

    /// Screenshot hook: `-splashAt 0.8` holds the motion at that second.
    #if DEBUG
    static let frozen = UserDefaults.standard.object(forKey: "splashAt") == nil ? nil : Optional(UserDefaults.standard.double(forKey: "splashAt"))
    #else
    static let frozen: Double? = nil
    #endif

    /// Every track at keyed frame `f`.
    struct Pose {
        var basketY, hop, lidX, lidY, lidTurn, lidOpacity, leap, sx, sy, spin, arm, top, away, fly, paper: Double
        init(_ f: Double) {
            let io = K.Ease.cubic(0.42, 0, 0.58, 1), out = K.Ease.cubic(0.2, 0.8, 0.4, 1)
            // The steamer bounces twice: kicked up as the lid pops, and squashed as Baobao lands back in it.
            basketY = K.track(f, [(24, 1, io), (27, 0.9, out), (34, 1.06, io), (40, 0.97, io), (45, 1, .linear),
                                  (63, 1, io), (66, 0.86, out), (72, 1.06, io), (77, 0.98, io), (82, 1, .linear)])
            hop = K.track(f, [(26, 0, out), (31, -14, .cubic(0.5, 0, 0.9, 0.5)), (36, 0, out), (39, -4, io), (42, 0, .linear),
                              (66, 0, out), (71, -6, .cubic(0.5, 0, 0.9, 0.5)), (75, 0, .linear)])
            lidY = K.track(f, [(26, 0, .cubic(0.1, 0.7, 0.3, 1)), (48, -260, .linear)])
            lidX = K.track(f, [(26, 0, .cubic(0.3, 0, 0.6, 1)), (48, 140, .linear)])
            lidTurn = K.track(f, [(26, 0, .cubic(0.2, 0.6, 0.4, 1)), (48, 1.3, .linear)])
            lidOpacity = K.track(f, [(38, 1, .linear), (48, 0, .linear)])
            leap = K.track(f, [(26, 87, .cubic(0.15, 0.7, 0.35, 1)), (44, -140, io), (50, -146, .cubic(0.55, 0, 0.95, 0.5)), (64, 0, .linear)])
            sy = K.track(f, [(26, 1, out), (30, 1.18, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 1.08, out),
                             (66, 0.8, io), (73, 1.06, io), (80, 1, .linear)])
            sx = K.track(f, [(26, 1, out), (30, 0.88, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 0.94, out),
                             (66, 1.18, io), (73, 0.97, io), (80, 1, .linear)])
            spin = K.track(f, [(30, 0, .cubic(0.45, 0, 0.25, 1)), (56, 2 * .pi, .linear)])
            arm = K.track(f, [(26, 0, io), (34, 1.4, io), (54, 1, io), (64, -0.2, out), (72, 0.9, io), (80, 0.5, io), (86, 0.9, io), (92, 0.5, .linear)])
            top = K.track(f, [(28, 1, io), (34, 1.25, io), (42, 0.8, io), (50, 1, .linear), (64, 1, io), (69, 0.72, io), (76, 1.12, io), (84, 1, .linear)])
            // Leaving: the steamer drops away, Baobao flies to the top bar, the paper fades off the app.
            away = K.track(f, [(86, 0, .cubic(0.5, 0, 0.9, 0.5)), (100, 1, .linear)])
            fly = K.track(f, [(86, 0, .cubic(0.5, 0, 0.2, 1)), (106, 1, .linear)])
            paper = K.track(f, [(90, 1, .linear), (108, 0, .linear)])
        }
    }

    final class Stage: UIView {
        let paper = CALayer(), steamer = CALayer(), lid = CALayer(), bao = CALayer()
        let puffs = SplashStage.puffs.map { _ in CAGradientLayer() }, sparkles = SplashStage.sparkles.map { _ in CALayer() }
        let shadow = CAShapeLayer()
        var built = false, playing = false
        var baoFrames: [(f: Double, image: CGImage)] = []
    }

    func makeUIView(context: Context) -> Stage {
        let v = Stage()
        v.isUserInteractionEnabled = false
        for l in [v.paper, v.shadow] + v.puffs + [v.bao, v.steamer, v.lid] + v.sparkles { v.layer.addSublayer(l) }
        return v
    }

    func updateUIView(_ v: Stage, context: Context) {
        guard size.width > 0 else { return }
        if !v.built { build(v, size: size) }
        guard play, !v.playing else { return }
        v.playing = true
        if let frozen = Self.frozen { place(v, at: Self.from + frozen * 60 * Self.speed, size: size) }
        else if still { place(v, at: Self.stillAt, size: size); fadeStill(v) } else { animate(v, size: size) }
        // The app is built in the hold, while the launch screen is still up.
        DispatchQueue.main.async { started() }
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Stage, context: Context) -> CGSize? { nil }

    private func image(_ view: some View, _ size: CGSize, scale: CGFloat) -> CGImage? {
        let r = ImageRenderer(content: view.frame(width: size.width, height: size.height))
        r.scale = scale
        return r.cgImage
    }

    private func build(_ v: Stage, size: CGSize) {
        v.built = true
        // Plain layers fade and grow into any change by default; these are set, not moved.
        CATransaction.begin(); CATransaction.setDisableActions(true); defer { CATransaction.commit() }
        let scale = v.traitCollection.displayScale
        v.paper.frame = CGRect(origin: .zero, size: size)
        v.paper.backgroundColor = UIColor(Ink.paper).resolvedColor(with: UITraitCollection(userInterfaceStyle: dark ? .dark : .light)).cgColor
        v.steamer.bounds = CGRect(x: 0, y: 0, width: 208, height: 92)
        v.steamer.anchorPoint = CGPoint(x: 0.5, y: 1)
        v.steamer.contents = image(Steamer(), v.steamer.bounds.size, scale: scale)
        v.lid.bounds = CGRect(x: 0, y: 0, width: 214, height: 50)
        v.lid.contents = image(SteamerLid(), v.lid.bounds.size, scale: scale)
        v.bao.bounds = CGRect(x: 0, y: 0, width: 150, height: 150)
        v.bao.contents = image(BaobaoMark(mood: .happy), v.bao.bounds.size, scale: scale)
        // Soft round puffs: pale grey-blue on the white page, so the steam shows; white on the dark one.
        let steam = dark ? UIColor(white: 1, alpha: 0.85) : UIColor(red: 0.84, green: 0.89, blue: 0.92, alpha: 1)
        for (l, p) in zip(v.puffs, Self.puffs) {
            l.type = .radial; l.startPoint = CGPoint(x: 0.5, y: 0.5); l.endPoint = CGPoint(x: 1, y: 1)
            l.colors = [steam.cgColor, steam.withAlphaComponent(steam.cgColor.alpha * 0.7).cgColor, steam.withAlphaComponent(0).cgColor]
            l.locations = [0, 0.45, 1]
            // The soft edge eats a third of the width: a little bigger, so neighbouring puffs run together into a cloud.
            l.bounds = CGRect(x: 0, y: 0, width: p.size * 1.3, height: p.size * 1.3)
        }
        let star = image(Sparkle().fill(Color(hex: 0xffc800)), CGSize(width: 24, height: 24), scale: scale)
        for (l, p) in zip(v.sparkles, Self.sparkles) { l.bounds = CGRect(x: 0, y: 0, width: p.size, height: p.size); l.contents = star }
        // The steamer's shadow on the table.
        v.shadow.bounds = CGRect(x: 0, y: 0, width: 196, height: 14)
        v.shadow.path = CGPath(ellipseIn: v.shadow.bounds, transform: nil)
        v.shadow.fillColor = UIColor.black.withAlphaComponent(dark ? 0.3 : 0.08).cgColor
        for l in [v.paper, v.steamer, v.lid, v.bao, v.shadow] + v.puffs + v.sparkles { l.contentsScale = scale }
        place(v, at: Self.from, size: size)
    }

    /// Where every layer is at keyed frame `f`.
    private struct Placed { var paper: Float; var steamer, lid, bao, shadow: (CGPoint, CATransform3D, Float); var puffs, sparkles: [(CGPoint, CATransform3D, Float)] }

    private func placed(_ f: Double, size: CGSize) -> Placed {
        let p = Pose(f)
        let c = CGPoint(x: size.width / 2, y: size.height / 2)
        // Baobao's centre sitting in the steamer, and its spot in the top bar (44 pt, centred in the nav bar).
        let rest = CGPoint(x: c.x, y: c.y - 55), bar = CGPoint(x: c.x, y: top + 23)
        let baoAt = CGPoint(x: rest.x + (bar.x - rest.x) * p.fly, y: rest.y + p.leap + (bar.y - rest.y) * p.fly)
        // Spin about the middle, squash about the feet, shrink toward the bar's size.
        let bao = CGAffineTransform(rotationAngle: p.spin)
            .concatenating(CGAffineTransform(translationX: 0, y: -75)).concatenating(CGAffineTransform(scaleX: p.sx, y: p.sy))
            .concatenating(CGAffineTransform(translationX: 0, y: 75)).concatenating(CGAffineTransform(scaleX: 1 - (1 - 44.0 / 150) * p.fly, y: 1 - (1 - 44.0 / 150) * p.fly))
        let lid = CGAffineTransform(rotationAngle: p.lidTurn)
        let steamerY = c.y - 6
        let puffs = Self.puffs.map { q -> (CGPoint, CATransform3D, Float) in
            let k = min(max((f - q.at) / 30, 0), 1), rise = K.eased(k, .cubic(0, 0, 0.58, 1))
            let alpha = k <= 0 || k >= 1 ? 0 : 0.95 * (k < 0.2 ? k / 0.2 : (1 - k) / 0.8)
            let s = 0.5 + 0.9 * k
            return (CGPoint(x: c.x + q.x + q.drift * rise, y: steamerY - (70 + q.size * 0.8) * rise), CATransform3DMakeScale(s, s, 1), Float(alpha))
        }
        let sparkles = Self.sparkles.map { q -> (CGPoint, CATransform3D, Float) in
            let k = min(max((f - q.at) / 18, 0), 1)
            let s = k <= 0 || k >= 1 ? 0 : K.track(k, [(0, 0, .cubic(0.2, 0.8, 0.4, 1)), (0.35, 1.15, .cubic(0.42, 0, 0.58, 1)), (1, 0, .linear)])
            let turn = CGAffineTransform(rotationAngle: 0.8 * k).scaledBy(x: s, y: s)
            return (CGPoint(x: rest.x + q.x, y: rest.y + q.y), CATransform3DMakeAffineTransform(turn), Float(k <= 0 || k >= 1 ? 0 : 1))
        }
        return Placed(
            paper: Float(p.paper),
            // The steamer's layer hangs from its bottom edge (frame centre + 46), so it squashes onto the table.
            steamer: (CGPoint(x: c.x, y: c.y + 40 + 60 * p.away + 46 + p.hop), CATransform3DMakeScale(1, p.basketY, 1), Float(1 - p.away)),
            lid: (CGPoint(x: c.x + p.lidX, y: c.y - 27 + p.lidY), CATransform3DMakeAffineTransform(lid), Float(p.lidOpacity)),
            bao: (baoAt, CATransform3DMakeAffineTransform(bao), 1),
            // Wider as the basket squashes, smaller and fainter while it is in the air, gone with it; it fades in, as the
            // launch screen's picture has none.
            shadow: (CGPoint(x: c.x, y: c.y + 86 + 60 * p.away), CATransform3DMakeScale((1 + (1 - p.basketY) * 0.6) * (1 + p.hop / 40), 1, 1), Float(min(1, (f - Self.from) / 8) * (1 - p.away) * (1 + p.hop / 25))),
            puffs: puffs, sparkles: sparkles)
    }

    private func place(_ v: Stage, at f: Double, size: CGSize) {
        let s = placed(f, size: size)
        CATransaction.begin(); CATransaction.setDisableActions(true)
        v.paper.opacity = s.paper
        for (l, x) in zip([v.steamer, v.lid, v.bao, v.shadow] + v.puffs + v.sparkles, [s.steamer, s.lid, s.bao, s.shadow] + s.puffs + s.sparkles) {
            l.position = x.0; l.transform = x.1; l.opacity = x.2
        }
        CATransaction.commit()
    }

    private func animate(_ v: Stage, size: CGSize) {
        let frames = stride(from: Self.from, through: Self.end, by: 1).map { placed($0, size: size) }
        let begin = v.layer.convertTime(CACurrentMediaTime(), from: nil) + Self.hold
        func play(_ l: CALayer, _ key: String, _ values: [Any], times: [NSNumber]? = nil, discrete: Bool = false) {
            let a = CAKeyframeAnimation(keyPath: key)
            a.values = values; a.keyTimes = times
            if discrete { a.calculationMode = .discrete }
            a.duration = Self.seconds - Self.hold; a.beginTime = begin
            a.fillMode = .both; a.isRemovedOnCompletion = false
            l.add(a, forKey: key)
        }
        play(v.paper, "opacity", frames.map(\.paper))
        let layers = [v.steamer, v.lid, v.bao, v.shadow] + v.puffs + v.sparkles
        let tracks: [(Placed) -> (CGPoint, CATransform3D, Float)] = [{ $0.steamer }, { $0.lid }, { $0.bao }, { $0.shadow }]
            + v.puffs.indices.map { i in { $0.puffs[i] } } + v.sparkles.indices.map { i in { $0.sparkles[i] } }
        for (l, track) in zip(layers, tracks) {
            let xs = frames.map(track)
            play(l, "position", xs.map { NSValue(cgPoint: $0.0) })
            play(l, "transform", xs.map { NSValue(caTransform3D: $0.1) })
            play(l, "opacity", xs.map(\.2))
        }
        // Baobao's arms and knot: pictures every third keyed frame (about 30 a second), drawn after the motion has
        // started so they don't hold it up; it is still tucked in the steamer for the first of them.
        DispatchQueue.main.async {
            // Frames of a moving picture are never looked at long enough to miss the third pixel (as in Film).
            let scale = min(2, v.traitCollection.displayScale)
            let keys = Array(stride(from: Self.from + 2, through: 92, by: 3))
            let pics = keys.compactMap { f -> CGImage? in
                let p = Pose(f)
                return image(BaobaoMark(mood: .happy, pose: BaobaoPose(armL: p.arm, armR: p.arm, top: p.top)), v.bao.bounds.size, scale: scale)
            }
            guard pics.count == keys.count, let rest = v.bao.contents else { return }
            play(v.bao, "contents", [rest] + pics, times: ([Self.from] + keys + [Self.end]).map { NSNumber(value: ($0 - Self.from) / (Self.end - Self.from)) }, discrete: true)
        }
        // shortcut: these wait for the main thread, which is building the app for about the first third of a second,
        // so the lid's pop can come late; play them from the render side if that shows on a phone.
        for (f, weight) in [(26.0, UIImpactFeedbackGenerator.FeedbackStyle.light), (64, .medium)] {
            DispatchQueue.main.asyncAfter(deadline: .now() + Self.hold + (f - Self.from) / 60 / Self.speed) { UIImpactFeedbackGenerator(style: weight).impactOccurred() }
        }
    }

    private func fadeStill(_ v: Stage) {
        let a = CAKeyframeAnimation(keyPath: "opacity")
        a.values = [1, 1, 0]; a.keyTimes = [0, 0.15 / Self.stillFade, 1] as [NSNumber]
        a.duration = Self.stillFade; a.fillMode = .both; a.isRemovedOnCompletion = false
        v.layer.add(a, forKey: "fade")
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
