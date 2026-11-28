import SwiftUI

/// Baobao's party for finishing a lesson, played like a short film on one clock: it hops three times, each landing a
/// little lower and with a squash, confetti bursts from it, the sparkles spin in, and the lesson's name rises beneath.
/// It plays over the whole app; tap to close, or it closes itself.
struct LessonCelebration: View {
    let lesson: Lesson
    let done: () -> Void
    @State private var start = Date.now
    @State private var arrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Seconds on the clock; every beat below is placed against these.
    private enum Beat {
        static let hops: [ClosedRange<Double>] = [0.45...1.00, 1.10...1.60, 1.70...2.15]
        /// How high each hop goes, in bun heights.
        static let heights: [Double] = [0.9, 0.65, 0.4]
        static let text = 0.75...1.15, sparkle = 0.55
        static let cannons = 0.2, burst = 0.50, secondBurst = 1.15
        static let end = 3.6, fade = 0.3
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = reduceMotion ? 1.4 : ctx.date.timeIntervalSince(start)
            GeometryReader { g in scene(t, g.size) }
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture { done() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Lesson complete. \(lesson.title)")
        .accessibilityHint("Tap to continue")
        .accessibilityAddTraits([.isModal, .isButton])
        .onAppear { arrived = true; Sfx.play(.lesson) }
        .task {
            AccessibilityNotification.Announcement("Lesson complete").post()
            try? await Task.sleep(for: .seconds(reduceMotion ? 2 : Beat.end))
            done()
        }
        .sensoryFeedback(.success, trigger: arrived)
    }

    private func scene(_ t: Double, _ size: CGSize) -> some View {
        let bun = min(size.width * 0.5, 210)
        let mid = CGPoint(x: size.width / 2, y: size.height * 0.40)
        let shown = progress(t, 0...0.25) * (1 - progress(t, (Beat.end - Beat.fade)...Beat.end))
        let p = reduceMotion ? Pose() : pose(t)
        let landings = Beat.hops.filter { t >= $0.upperBound }.count
        let rise = progress(t, Beat.text)
        return ZStack {
            Color.black.opacity(0.58 * shown)
            if !reduceMotion {
                // Two cannons from the bottom corners, then Baobao's own pop on its first and second hops.
                Confetti(t: t, bursts: [
                    .init(at: Beat.cannons, origin: CGPoint(x: -10, y: size.height + 10), angle: -.pi * 0.34, spread: 0.32, speed: size.height * 2.8, count: 70),
                    .init(at: Beat.cannons, origin: CGPoint(x: size.width + 10, y: size.height + 10), angle: -.pi * 0.66, spread: 0.32, speed: size.height * 2.8, count: 70),
                    .init(at: Beat.burst, origin: CGPoint(x: mid.x, y: mid.y - bun * 0.1), angle: -.pi / 2, spread: 0.84, speed: 900, count: 44),
                    .init(at: Beat.secondBurst, origin: CGPoint(x: mid.x, y: mid.y - bun * 0.1), angle: -.pi / 2, spread: 0.84, speed: 900, count: 20),
                ])
                .allowsHitTesting(false)
                ForEach(0..<4) { i in sparkle(i, t, bun).position(x: mid.x + Self.sparkleSpots[i].x * bun, y: mid.y + Self.sparkleSpots[i].y * bun) }
            }
            BaobaoMark(mood: .happy)
                .frame(width: bun, height: bun)
                .scaleEffect(x: 1 + p.squash, y: 1 - p.squash, anchor: .bottom)
                .rotationEffect(.degrees(p.tilt), anchor: .bottom)
                .offset(y: -p.lift * bun)
                .scaleEffect(0.5 + 0.5 * spring(progress(t, 0...0.4)))
                .position(mid)
            VStack(spacing: 6) {
                Text("Lesson complete!").font(.display(32, .black, relativeTo: .largeTitle))
                Text(lesson.title).font(.han(22)).lineLimit(1).minimumScaleFactor(0.6)
                Text("\(lesson.words.count) words learned").font(.subheadline.weight(.semibold)).foregroundStyle(.white.opacity(0.75))
            }
            .padding(.horizontal, 24)
            .opacity(rise)
            .offset(y: 16 * (1 - rise))
            .position(x: mid.x, y: mid.y + bun * 0.5 + 90)
        }
        .opacity(shown)
        .foregroundStyle(.white)
        .sensoryFeedback(.impact(weight: .light), trigger: landings)
    }

    // MARK: Motion

    private struct Pose { var lift = 0.0, squash = 0.0, tilt = 0.0 }

    private static let sparkleSpots = [CGPoint(x: -0.62, y: -0.3), CGPoint(x: 0.64, y: -0.5), CGPoint(x: -0.5, y: 0.25), CGPoint(x: 0.56, y: 0.12)]

    /// Where Baobao is at time `t`: crouching before each hop, stretched in the air, squashed on landing.
    private func pose(_ t: Double) -> Pose {
        var p = Pose()
        for (i, hop) in Beat.hops.enumerated() {
            let crouch = (hop.lowerBound - 0.12)...hop.lowerBound
            if crouch.contains(t) { p.squash = 0.14 * sin(.pi * progress(t, crouch)) }
            if hop.contains(t) {
                let u = progress(t, hop)
                p.lift = Beat.heights[i] * 4 * u * (1 - u)
                p.squash = -0.07 * 4 * u * (1 - u)
                p.tilt = (i.isMultiple(of: 2) ? 1 : -1) * 7 * sin(.pi * u)
            }
            let land = hop.upperBound...(hop.upperBound + 0.16)
            if land.contains(t) { p.squash = 0.2 * (1 - progress(t, land)) * sin(.pi * min(1, progress(t, land) * 1.6 + 0.1)) }
        }
        return p
    }

    /// One sparkle: spins in on a spring, then twinkles.
    private func sparkle(_ i: Int, _ t: Double, _ bun: CGFloat) -> some View {
        let from = Beat.sparkle + Double(i) * 0.12
        let k = progress(t, from...from + 0.5)
        let twinkle = 1 + 0.15 * sin((t - from) * 6 + Double(i) * 2)
        return Sparkle()
            .fill(Palette.streakCore)
            .frame(width: bun * 0.17, height: bun * 0.17)
            .scaleEffect(spring(k) * twinkle)
            .rotationEffect(.degrees(100 * (1 - k)))
            .opacity(min(1, k * 3))
    }

    private func progress(_ t: Double, _ r: ClosedRange<Double>) -> Double { min(1, max(0, (t - r.lowerBound) / (r.upperBound - r.lowerBound))) }
    /// A damped spring from 0 to 1 that overshoots once.
    private func spring(_ x: Double) -> Double { x <= 0 ? 0 : x >= 1 ? 1 : 1 - exp(-6 * x) * cos(9 * x) }
}

/// Paper confetti: bursts from a few points, slowed by the air, then flutters down, each piece flipping and swaying.
/// The paths are plain physics of a fixed set of pieces, so every replay looks the same.
private struct Confetti: View {
    let t: Double
    let bursts: [Burst]

    struct Burst {
        /// When it goes off, in seconds on the clock; where from; the middle of its fan (radians, up is -π/2) and its width
        /// (fraction of π); top launch speed (points a second before drag); how many pieces.
        let at: Double, origin: CGPoint, angle: Double, spread: Double, speed: Double, count: Int
    }

    private static let colors: [Color] = [Palette.streak, Palette.streakCore, Color(hex: Palette.pink), Color(hex: Palette.blue),
                                          Color(hex: Palette.green), Color(hex: Palette.lilac)]
    private static let life = 3.2

    var body: some View {
        Canvas { ctx, _ in
            var n = 0
            for burst in bursts {
                let tau = t - burst.at
                defer { n += burst.count }
                guard tau > 0, tau < Self.life else { continue }
                for j in 0..<burst.count {
                    let i = n + j
                    func r(_ k: Int) -> Double { let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453; return x - x.rounded(.down) }
                    let angle = burst.angle + (r(1) - 0.5) * .pi * burst.spread
                    let speed = burst.speed * (0.45 + 0.55 * r(2))
                    // Air drag eats the launch fast; then it falls at a gentle terminal speed, swaying side to side.
                    let travel = speed * (1 - exp(-3.2 * tau)) / 3.2
                    let fall = 230 * (tau - (1 - exp(-2.2 * tau)) / 2.2) * 2.2
                    let sway = sin(tau * (3 + 3 * r(3)) + r(4) * 6) * 18 * min(tau, 1)
                    let x = burst.origin.x + cos(angle) * travel + sway
                    let y = burst.origin.y + sin(angle) * travel + fall
                    let size = 8 + 8 * r(5)
                    var c = ctx
                    c.opacity = min(1, (Self.life - tau) / 0.6)
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .radians(r(6) * 6 + (r(7) - 0.5) * 10 * tau))
                    // Flipping over: the piece narrows to an edge and widens again.
                    c.scaleBy(x: 1, y: max(abs(cos(tau * (5 + 6 * r(8)) + r(9) * 3)), 0.08))
                    let kind = Int(r(10) * 10)
                    let rect = kind < 6 ? CGRect(x: -size / 2, y: -size * 0.3, width: size, height: size * 0.6)  // paper strip
                                        : CGRect(x: -size * 0.35, y: -size * 0.35, width: size * 0.7, height: size * 0.7) // dot
                    let shape = kind < 6 ? Path(roundedRect: rect, cornerRadius: 1.5) : Path(ellipseIn: rect)
                    c.fill(shape, with: .color(Self.colors[Int(r(11) * Double(Self.colors.count)) % Self.colors.count]))
                }
            }
        }
    }
}
