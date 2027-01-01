import SwiftUI
import Charts

/// A drawing as a loop of pictures. The frames are drawn once, from code, and kept.
@MainActor struct Film {
    let key: String
    let size: CGSize
    /// Frames in one loop; 1 for a still picture.
    var count = 1
    var seconds = 2.4
    /// Draws the frame at `t` (0 to 1); `blink` is asked for once every second loop.
    var blinks = false
    /// Shows the picked mascot, so it is drawn again for another one.
    var mascot = false
    let draw: (_ t: Double, _ blink: Bool) -> AnyView

    private static var kept: [String: UIImage] = [:]
    /// The frames with the mascot in them, and whose they are: another one's are let go, not kept beside them.
    private static var keptMascot: (name: String, frames: [String: UIImage]) = ("", [:])

    private func id(_ i: Int, _ blink: Bool) -> String { "\(key) \(Int(size.width)) \(i)\(blink)" }

    private func kept(_ i: Int, _ blink: Bool) -> UIImage? {
        if mascot, Self.keptMascot.name != Mascot.current.name { Self.keptMascot = (Mascot.current.name, [:]) }
        return mascot ? Self.keptMascot.frames[id(i, blink)] : Self.kept[id(i, blink)]
    }

    /// Whether the whole loop has been drawn before.
    var isKept: Bool { kept(count - 1, false) != nil }

    func frame(_ i: Int, blink: Bool = false) -> UIImage {
        if let hit = kept(i, blink) { return hit }
        let id = id(i, blink)
        let r = ImageRenderer(content: draw(Double(i) / Double(count), blink).frame(width: size.width, height: size.height))
        // Frames of a moving picture are never looked at long enough to miss the third pixel.
        r.scale = count > 1 && size.width > 60 ? 2 : 3
        let image = r.uiImage ?? UIImage()
        if mascot { Self.keptMascot.frames[id] = image } else { Self.kept[id] = image }
        return image
    }

    static func icon(_ icon: Icon, size: CGFloat) -> Film {
        let moves: Set<Icon> = [.cards, .lessons, .speaker, .radicals, .chart, .gear, .flame, .clock, .star, .bell]
        // The clock's hand goes all the way round, so it takes its time.
        let count = !moves.contains(icon) ? 1 : icon == .clock ? 48 : icon == .flame ? 36 : 24
        return Film(key: icon.rawValue, size: CGSize(width: size, height: size), count: count, seconds: icon == .clock ? 5 : icon == .flame ? Flame.seconds : 2) { t, _ in AnyView(Canvas { c, s in c.scaleBy(x: s.width / 48, y: s.height / 48); icon.draw(c, t: t) }) }
    }

    /// The word over the lesson to do next.
    static func bubble(_ text: String, _ hex: UInt32, dark: Bool) -> Film {
        let font = UIFont.systemFont(ofSize: 14, weight: .heavy)
        let w = (text.uppercased() as NSString).size(withAttributes: [.font: font]).width
        return Film(key: "bubble-\(text)\(hex)\(dark)", size: CGSize(width: ceil(w) + 32, height: 44)) { _, _ in
            let box = RoundedRectangle(cornerRadius: 11, style: .continuous)
            let edge = Color(hex: dark ? 0x37464f : 0xe5e5e5)
            return AnyView(VStack(spacing: 1) {
                Text(text.uppercased()).font(.system(size: 14, weight: .heavy)).foregroundStyle(Color(hex: hex)).fixedSize()
                    .frame(maxWidth: .infinity).frame(height: 34)
                    .background { box.fill(Color(hex: dark ? 0x202f36 : 0xffffff)); box.strokeBorder(edge, lineWidth: 2) }
                    .background { box.fill(edge).offset(y: 3) }
                Path { $0.addLines([CGPoint(x: 0, y: 0), CGPoint(x: 16, y: 0), CGPoint(x: 8, y: 9)]) }.fill(edge).frame(width: 16, height: 9)
            }.padding(.horizontal, 1))
        }
    }

    /// A coloured ring, for ripples.
    static func ring(_ hex: UInt32, size: CGFloat) -> Film {
        Film(key: "ring-\(hex)", size: CGSize(width: size, height: size)) { _, _ in AnyView(Circle().strokeBorder(Color(hex: hex), lineWidth: size * 0.08)) }
    }

    /// Three beads hopping one after another: something is loading.
    static func beads(size: CGFloat) -> Film {
        Film(key: "beads", size: CGSize(width: size, height: size * 0.6), count: 24, seconds: 0.9) { t, _ in
            AnyView(Canvas { c, s in
                c.scaleBy(x: s.width / 50, y: s.width / 50)
                for (i, hex) in [Palette.grass, Palette.sky, Palette.tangerine].enumerated() {
                    let up = max(0, sin(2 * .pi * (t - Double(i) * 0.14)))
                    c.dot(9 + CGFloat(i) * 16, 23 - 15 * up, 6, hex)
                }
            })
        }
    }

    /// Baobao busy with something; `size` is his body, the props reach outside it.
    static func pose(_ pose: Pose, size: CGFloat) -> Film {
        Film(key: "pose-\(pose.rawValue)", size: PosedMascot.frame(size), count: 20, seconds: pose == .asleep ? 3 : 1.8, blinks: true, mascot: true) { t, blink in
            AnyView(PosedMascot(pose: pose, size: size, t: t, blink: blink))
        }
    }

    /// Baobao himself: his arms sway (one waves hello), his top bounces.
    static func mark(_ mood: Mood, size: CGFloat, waves: Bool) -> Film {
        Film(key: "mark-\(mood)\(waves)", size: CGSize(width: size, height: size), count: 20, seconds: 1.6, blinks: true, mascot: true) { t, blink in
            let w = sin(2 * .pi * t)
            return AnyView(MascotMark(mood: mood, blink: blink, pose: MascotPose(armL: 0.15 + 0.15 * w, armR: waves ? 1.9 + 0.4 * w : 0.15 - 0.15 * w, top: 1 + 0.07 * w)))
        }
    }
}

/// Plays a film and moves it about, over and over; still under Reduce Motion.
/// Core Animation plays it in the render server: as a SwiftUI animation it redrew the page 120 times a second for as
/// long as it was on screen, so Home kept the CPU busy while it sat still.
struct Moving: UIViewRepresentable {
    let film: Film
    /// Degrees it sways each way, points it lifts, and points it wanders sideways and back.
    var tilt = 0.0
    var bob: CGFloat = 0
    var drift: CGFloat = 0
    /// How far it breathes in and out (0.04 is 4 %).
    var breathe = 0.0
    /// Points it falls each loop, fading in and out: petals.
    var fall: CGFloat = 0
    /// Grows by this much while fading away: a ripple.
    var ripple = 0.0
    var period = 2.4
    /// Seconds into the loop it starts, so neighbours don't move as one.
    var offset = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduce
    /// Read so a new mascot picked in Settings redraws the film.
    @AppStorage(Settings.mascot) private var mascot = Mascot.baobao

    final class Box: UIView {
        let image = UIImageView()
        /// Where it turns and squashes: near the base, except a ripple, from the middle.
        var pivot = 0.9
        var key = ""
        var loading: Task<Void, Never>?
        override init(frame: CGRect) {
            super.init(frame: frame)
            image.contentMode = .scaleAspectFit
            addSubview(image)
        }
        required init?(coder: NSCoder) { fatalError() }
        override func layoutSubviews() {
            super.layoutSubviews()
            image.layer.anchorPoint = CGPoint(x: 0.5, y: pivot)
            image.bounds = CGRect(origin: .zero, size: bounds.size)
            image.center = CGPoint(x: bounds.midX, y: bounds.minY + bounds.height * pivot)
        }
    }

    func makeUIView(context: Context) -> Box {
        let box = Box()
        box.isUserInteractionEnabled = false
        box.pivot = ripple > 0 ? 0.5 : 0.9
        return box
    }

    func sizeThatFits(_ proposal: ProposedViewSize, uiView: Box, context: Context) -> CGSize? { film.size }

    static func dismantleUIView(_ box: Box, coordinator: ()) { box.loading?.cancel() }

    func updateUIView(_ box: Box, context: Context) {
        let layer = box.image.layer
        let key = "\(film.key) \(film.size.width) \(reduce)\(film.mascot ? mascot.rawValue : "")"
        if box.key != key {
            // A new film in place of another (a new face): crossfaded, not snapped.
            let swap = !box.key.isEmpty
            box.key = key
            box.loading?.cancel()
            layer.removeAllAnimations()
            if swap && !reduce {
                let fade = CATransition(); fade.type = .fade; fade.duration = 0.18
                layer.add(fade, forKey: "swap")
            }
            box.image.image = film.frame(0)
            if film.count > 1 && !reduce { box.loading = Task { await play(on: layer) } }
        }
        guard !reduce else { return }
        // Added once: re-adding on every SwiftUI update would restart the loop.
        func loop(_ path: String, _ values: [Double], _ times: [NSNumber]? = nil, linear: Bool = false) {
            guard layer.animation(forKey: path) == nil else { return }
            let a = CAKeyframeAnimation(keyPath: path)
            a.values = values; a.keyTimes = times
            if !linear { a.timingFunctions = Array(repeating: CAMediaTimingFunction(name: .easeInEaseOut), count: values.count - 1) }
            add(a, to: layer, key: path, seconds: period)
        }
        let r = tilt * .pi / 180
        if tilt != 0 { loop("transform.rotation.z", [0, -r, r, 0], [0, 0.25, 0.75, 1]) }
        if bob != 0 { loop("transform.translation.y", [0, -bob, 0]) }
        if drift != 0 { loop("transform.translation.x", [-drift, drift, -drift]) }
        if breathe != 0 { loop("transform.scale.y", [1, 1 - breathe, 1]); loop("transform.scale.x", [1, 1 + breathe, 1]) }
        if fall != 0 { loop("transform.translation.y", [0, fall], linear: true); loop("opacity", [0, 1, 1, 0], [0, 0.15, 0.8, 1], linear: true) }
        if ripple != 0 { loop("transform.scale", [1, 1 + ripple]); loop("opacity", [0.55, 0]) }
    }

    private func add(_ a: CAKeyframeAnimation, to layer: CALayer, key: String, seconds: Double) {
        a.duration = seconds; a.repeatCount = .infinity; a.timeOffset = offset
        a.isRemovedOnCompletion = false  // keeps looping after the app comes back from the background
        layer.add(a, forKey: key)
    }

    /// Draws the frames one at a time, letting the page through between them, then plays them.
    private func play(on layer: CALayer) async {
        var loop: [CGImage] = []
        // Drawing holds up the main thread, so not while the page that brought the film in is still moving into place.
        let ready = film.isKept
        if !ready { try? await Task.sleep(for: .milliseconds(600)) }
        for i in 0..<film.count {
            guard !Task.isCancelled else { return }
            guard let f = film.frame(i).cgImage else { return }
            loop.append(f)
            // A pause, not a yield: a yield ran the next drawing before the screen had its turn.
            if !ready { try? await Task.sleep(for: .milliseconds(8)) }
        }
        var frames = loop
        if film.blinks {
            let at = film.count / 2
            var second = loop
            for i in [at, at + 1] { if let f = film.frame(i, blink: true).cgImage { second[i] = f } }
            frames += loop + second
        }
        guard !Task.isCancelled else { return }
        let a = CAKeyframeAnimation(keyPath: "contents")
        a.values = frames; a.calculationMode = .discrete
        add(a, to: layer, key: "film", seconds: film.seconds * Double(frames.count) / Double(film.count))
    }
}

/// The app's spinner.
struct Loading: View {
    var size: CGFloat = 50
    var body: some View { Moving(film: .beads(size: size)).accessibilityLabel("Loading") }
}

/// An icon that moves.
struct MovingIcon: View {
    let icon: Icon
    @ScaledMetric private var side: CGFloat
    init(_ icon: Icon, size: CGFloat = 24) { self.icon = icon; _side = ScaledMetric(wrappedValue: size) }
    var body: some View {
        Moving(film: .icon(icon, size: side.rounded()), tilt: icon == .words || icon == .bookmark ? 7 : 0, bob: icon == .book || icon == .home ? side * 0.07 : 0)
            .accessibilityHidden(true)
    }
}

/// Baobao alive: he breathes, blinks and sways. Tapped, he jumps; again, he spins; once more, he dances.
struct LiveMascot: View {
    let film: Film
    @State private var taps = 0
    @Environment(\.accessibilityReduceMotion) private var reduce
    init(mood: Mood = .idle, size: CGFloat, waves: Bool = false) { film = .mark(mood, size: size, waves: waves) }
    init(_ pose: Pose, size: CGFloat) { film = .pose(pose, size: size) }

    var body: some View {
        let trick = (taps + 2) % 3, spins = trick == 1 && !reduce, dances = trick == 2 && !reduce
        Moving(film: film, breathe: 0.025, period: 2)
            .keyframeAnimator(initialValue: (y: 0.0, sx: 1.0, sy: 1.0, turn: 0.0, lean: 0.0), trigger: taps) { view, k in
                view.rotationEffect(.degrees(k.turn)).rotationEffect(.degrees(k.lean), anchor: .bottom)
                    .scaleEffect(x: k.sx, y: k.sy, anchor: .bottom).offset(y: k.y)
            } keyframes: { _ in
                // Back to 0 with no move at the end, or the next tap would unwind the spin.
                KeyframeTrack(\.turn) { LinearKeyframe(0, duration: 0.08); CubicKeyframe(spins ? 360 : 0, duration: 0.4); MoveKeyframe(0) }
                KeyframeTrack(\.lean) {
                    CubicKeyframe(dances ? -13 : 0, duration: 0.14); CubicKeyframe(dances ? 13 : 0, duration: 0.2)
                    CubicKeyframe(dances ? -10 : 0, duration: 0.2); CubicKeyframe(dances ? 6 : 0, duration: 0.18); CubicKeyframe(0, duration: 0.18)
                }
                KeyframeTrack(\.y) { CubicKeyframe(0, duration: 0.1); CubicKeyframe(reduce ? 0 : spins ? -34 : dances ? -6 : -24, duration: 0.18); CubicKeyframe(0, duration: 0.17) }
                KeyframeTrack(\.sy) { CubicKeyframe(0.86, duration: 0.1); CubicKeyframe(1.08, duration: 0.18); CubicKeyframe(0.88, duration: 0.2); SpringKeyframe(1, duration: 0.3) }
                KeyframeTrack(\.sx) { CubicKeyframe(1.1, duration: 0.1); CubicKeyframe(0.95, duration: 0.18); CubicKeyframe(1.1, duration: 0.2); SpringKeyframe(1, duration: 0.3) }
            }
            // His picture is a UIView that takes no touches: without a shape of its own the tap fell through it.
            .contentShape(.rect)
            .onTapGesture { taps += 1 }
            .sensoryFeedback(.impact(weight: .light), trigger: taps)
            .accessibilityHidden(true)
    }
}

/// Stars and confetti thrown out once, when it appears. On the render server, so a save happening meanwhile doesn't hold it up.
struct Burst: UIViewRepresentable {
    var reach: CGFloat = 60
    @Environment(\.accessibilityReduceMotion) private var reduce
    final class Box: UIView {
        var reach: CGFloat = 0
        private var fired = false
        override func layoutSubviews() {
            super.layoutSubviews()
            guard !fired, reach > 0, bounds.width > 0 else { return }
            fired = true
            let colors = [Palette.grass, Palette.sky, Palette.grape, Palette.rose, 0xffc83d, Palette.cherry]
            for i in 0..<14 {
                let bit = CAShapeLayer(), side = CGFloat.random(in: 7...12)
                bit.path = (i % 3 == 0 ? Icon.starPath(0, 0, side * 0.8) : Path(roundedRect: CGRect(x: -side / 2, y: -side / 4, width: side, height: side / 2), cornerRadius: 2)).cgPath
                bit.fillColor = UIColor(hex: colors[i % colors.count]).cgColor
                bit.position = CGPoint(x: bounds.midX, y: bounds.midY)
                bit.opacity = 0
                layer.addSublayer(bit)
                let a = Double(i) / 14 * 2 * .pi + .random(in: -0.2...0.2), d = reach * .random(in: 0.65...1.1)
                let path = CGMutablePath()
                path.move(to: bit.position)
                let end = CGPoint(x: bounds.midX + d * cos(a), y: bounds.midY + d * sin(a))
                path.addQuadCurve(to: CGPoint(x: end.x, y: end.y + reach * 0.35), control: CGPoint(x: end.x, y: end.y - reach * 0.2))
                let move = CAKeyframeAnimation(keyPath: "position"); move.path = path
                let turn = CABasicAnimation(keyPath: "transform.rotation.z"); turn.toValue = Double.random(in: -6...6)
                let fade = CAKeyframeAnimation(keyPath: "opacity"); fade.values = [1, 1, 0]; fade.keyTimes = [0, 0.6, 1]
                let all = CAAnimationGroup()
                all.animations = [move, turn, fade]; all.duration = .random(in: 0.6...0.9); all.timingFunction = CAMediaTimingFunction(name: .easeOut)
                bit.add(all, forKey: "burst")
            }
        }
    }
    func makeUIView(context: Context) -> Box { let b = Box(); b.isUserInteractionEnabled = false; b.reach = reduce ? 0 : reach; return b }
    func updateUIView(_ box: Box, context: Context) {}
}

/// Pops into place when the page first shows it, a beat after the one before.
private struct PopIn: ViewModifier {
    let index: Int
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        content
            .scaleEffect(shown || reduce ? 1 : 0.86)
            .offset(y: shown || reduce ? 0 : 26)
            .opacity(shown ? 1 : 0)
            .onAppear { withAnimation(.spring(duration: 0.5, bounce: 0.35).delay(Double(min(index, 8)) * 0.06)) { shown = true } }
    }
}
extension View { func popIn(_ index: Int = 0) -> some View { modifier(PopIn(index: index)) } }

/// An answered tile: the right one hops up, a wrong one shakes its head. Nothing while `right` is nil.
private struct Answered: ViewModifier {
    let right: Bool?
    @State private var plays = 0
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        let shake = right == false && !reduce ? 1.0 : 0, hop = right == true && !reduce ? 1.08 : 1
        content
            .keyframeAnimator(initialValue: (x: 0.0, scale: 1.0), trigger: plays) { view, k in
                view.scaleEffect(k.scale).offset(x: k.x)
            } keyframes: { _ in
                KeyframeTrack(\.x) {
                    CubicKeyframe(-9 * shake, duration: 0.06); CubicKeyframe(8 * shake, duration: 0.09)
                    CubicKeyframe(-5 * shake, duration: 0.09); CubicKeyframe(3 * shake, duration: 0.08); CubicKeyframe(0, duration: 0.08)
                }
                KeyframeTrack(\.scale) { CubicKeyframe(hop, duration: 0.12); SpringKeyframe(1, duration: 0.5, spring: .bouncy); MoveKeyframe(1) }
            }
            .onChange(of: right) { if right != nil { plays += 1 } }
    }
}

/// A chart that draws its lines from left to right once it is scrolled into view; the figures around it stand from the start.
private struct DrawsIn: ViewModifier {
    @State private var shown = false
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View {
        content
            .chartPlotStyle { plot in
                // Wider than the plot, so the dots at its ends aren't cut.
                plot.mask { Rectangle().padding(-12).scaleEffect(x: shown || reduce ? 1 : 0, anchor: .leading) }
            }
            .onScrollVisibilityChange(threshold: 0.4) { if $0 && !shown { withAnimation(.easeInOut(duration: 0.9)) { shown = true } } }
    }
}

extension View {
    func answered(_ right: Bool?) -> some View { modifier(Answered(right: right)) }
    func drawsIn() -> some View { modifier(DrawsIn()) }
    /// A figure whose digits roll when it changes.
    func rolls(_ n: Int) -> some View { contentTransition(.numericText(value: Double(n))).animation(.smooth, value: n) }
}

extension AnyTransition {
    /// One question or round pushing the last off to the left.
    static func next(still: Bool) -> AnyTransition {
        still ? .opacity : .asymmetric(insertion: .move(edge: .trailing), removal: .move(edge: .leading)).combined(with: .opacity)
    }
}

/// One of two marks in the same place, both always there: this one grows in while it is `on`, as the other shrinks away.
/// Swapped with an if, they jumped.
private struct Swaps: ViewModifier {
    let on: Bool
    @Environment(\.accessibilityReduceMotion) private var reduce
    func body(content: Content) -> some View { content.scaleEffect(on || reduce ? 1 : 0.4).opacity(on ? 1 : 0) }
}
extension View { func swaps(_ on: Bool) -> some View { modifier(Swaps(on: on)) } }

/// A thick tick that draws itself.
struct CheckTick: View {
    var size: CGFloat = 16
    @State private var drawn = 0.0
    @Environment(\.accessibilityReduceMotion) private var reduce
    var body: some View {
        TickShape().trim(from: 0, to: reduce ? 1 : drawn)
            .stroke(.foreground, style: StrokeStyle(lineWidth: size * 0.24, lineCap: .round, lineJoin: .round))
            .frame(width: size, height: size)
            .onAppear { withAnimation(.easeOut(duration: 0.35).delay(0.15)) { drawn = 1 } }
            .accessibilityHidden(true)
    }
    private struct TickShape: Shape {
        func path(in r: CGRect) -> Path {
            Path { p in
                p.move(to: CGPoint(x: r.width * 0.12, y: r.height * 0.54)); p.addLine(to: CGPoint(x: r.width * 0.4, y: r.height * 0.8)); p.addLine(to: CGPoint(x: r.width * 0.88, y: r.height * 0.22))
            }
        }
    }
}

/// A white speaker whose waves ripple out each time `plays` goes up.
struct SpeakerMark: View {
    let plays: Int
    let size: CGFloat
    private static let cone = SVGShape("M3 18Q3 15 6 15H13L23 7Q26 5 26 9V39Q26 43 23 41L13 33H6Q3 33 3 30Z", box: 48)
    var body: some View {
        ZStack {
            Self.cone.fill(.foreground)
            wave("M32 17Q37 24 32 31", delay: 0)
            wave("M38 10Q48 24 38 38", delay: 0.12)
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
    private func wave(_ d: String, delay: Double) -> some View {
        SVGShape(d, box: 48).stroke(.foreground, style: StrokeStyle(lineWidth: size * 0.1, lineCap: .round))
            .keyframeAnimator(initialValue: 1.0, trigger: plays) { view, k in
                view.opacity(k).scaleEffect(0.7 + 0.3 * k, anchor: .leading)
            } keyframes: { _ in
                LinearKeyframe(1, duration: delay)
                LinearKeyframe(0.1, duration: 0.08); CubicKeyframe(1, duration: 0.24)
                LinearKeyframe(0.1, duration: 0.08); CubicKeyframe(1, duration: 0.24)
                LinearKeyframe(0.1, duration: 0.08); CubicKeyframe(1, duration: 0.24)
            }
    }
}

/// Settings and sidebar labels: one of the drawn icons in front of the text.
extension Label where Title == Text, Icon == IconView {
    init(_ title: String, icon: Baobao.Icon) { self.init { Text(title) } icon: { IconView(icon: icon, size: 28) } }
}
extension Button where Label == SwiftUI.Label<Text, IconView> {
    init(_ title: String, icon: Icon, action: @escaping () -> Void) { self.init(action: action) { SwiftUI.Label(title, icon: icon) } }
}
