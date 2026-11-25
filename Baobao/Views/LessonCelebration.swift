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
        static let burst = 0.50, secondBurst = 1.15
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
                Confetti(t: t, origin: CGPoint(x: mid.x, y: mid.y - bun * 0.1), bursts: [Beat.burst, Beat.secondBurst])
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

/// Confetti bursting up and out of one point, then falling: the paths are plain physics of a fixed set of pieces.
private struct Confetti: View {
    let t: Double
    let origin: CGPoint
    /// When each burst goes off, in seconds on the clock.
    let bursts: [Double]

    private struct Piece { let angle, speed, size, spin, hue: Double; let round: Bool; let burst: Int }
    private static let colors: [Color] = [Palette.streak, Palette.streakCore, Color(hex: Palette.pink), Color(hex: Palette.blue),
                                          Color(hex: Palette.green), Color(hex: Palette.lilac)]
    private static let pieces: [Piece] = (0..<64).map { i in
        func r(_ k: Int) -> Double { let x = sin(Double(i * 127 + k * 311) * 12.9898) * 43758.5453; return x - x.rounded(.down) }
        return Piece(angle: -.pi * (0.08 + 0.84 * r(1)), speed: 340 + 560 * r(2), size: 7 + 7 * r(3), spin: (r(4) - 0.5) * 14,
                     hue: r(5) * Double(colors.count), round: r(6) < 0.3, burst: i < 44 ? 0 : 1)
    }

    var body: some View {
        Canvas { ctx, size in
            for piece in Self.pieces {
                let tau = t - bursts[min(piece.burst, bursts.count - 1)]
                guard tau > 0, tau < 2.6 else { continue }
                // Fast at first, then drag slows it, and gravity takes over.
                let travel = piece.speed * (1 - exp(-3 * tau)) / 3
                let x = origin.x + cos(piece.angle) * travel
                let y = origin.y + sin(piece.angle) * travel + 0.5 * 900 * tau * tau
                var c = ctx
                c.opacity = min(1, (2.6 - tau) / 0.6)
                c.translateBy(x: x, y: y)
                c.rotate(by: .radians(piece.spin * tau))
                let rect = CGRect(x: -piece.size / 2, y: -piece.size * 0.3, width: piece.size, height: piece.size * 0.6)
                let shape = piece.round ? Path(ellipseIn: rect) : Path(roundedRect: rect, cornerRadius: 2)
                c.fill(shape, with: .color(Self.colors[Int(piece.hue) % Self.colors.count]))
            }
        }
    }
}
