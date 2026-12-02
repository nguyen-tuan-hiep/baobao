import SwiftUI
import SwiftData

/// Shown once a day, when today's first minute lights the streak; laid out and played like Duolingo's streak screen,
/// with Baobao (in sunglasses, wrapped in flame) for the mascot. Baobao bursts into flame; yesterday's count rolls
/// up to today's while today's circle on the week row stamps white; then Share and Continue come up.
struct StreakCelebration: View {
    let close: () -> Void
    @Query private var days: [StudyDay]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var counted = 0

    private static let orange = Color(hex: 0xff9600)
    private static let cream = Color(hex: 0xffefc2)

    var body: some View {
        let streak = Progress.streak(days)
        ZStack {
            Self.orange.ignoresSafeArea()

            VStack(spacing: 0) {
                Spacer()
                FlameBaobao(still: reduceMotion)

                // Yesterday's count rolls up to today's.
                Text("\(step >= 3 ? streak : max(streak - 1, 0))")
                    .font(.display(132, .black))
                    .monospacedDigit()
                    .foregroundStyle(LinearGradient(colors: [Color(hex: 0xfff8d6), Color(hex: 0xffd75e)], startPoint: .top, endPoint: .bottom))
                    .contentTransition(.numericText(countsDown: false))
                    .keyframeAnimator(initialValue: 1.0, trigger: counted) { view, s in view.scaleEffect(s) } keyframes: { _ in
                        CubicKeyframe(1.15, duration: 0.12)
                        SpringKeyframe(1, duration: 0.4, spring: .bouncy)
                    }
                    .padding(.top, 4)
                Text("day streak")
                    .font(.display(30, .heavy))
                    .foregroundStyle(Self.cream)
                    .padding(.top, -18)

                WeekRow(days: days, tickToday: step >= 3)
                    .padding(.top, 40)
                Spacer()

                Button(action: close) {
                    Text("CONTINUE").font(.display(16, .heavy)).tracking(0.8).foregroundStyle(Self.orange)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(Chunky(face: .white, edge: Color(hex: 0xe5e5e5), shape: RoundedRectangle(cornerRadius: 16, style: .continuous), depth: 4))
                .padding(.bottom, 24)
                .opacity(step >= 4 ? 1 : 0)
            }
            .padding(.horizontal, 20).padding(.bottom, 16)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .sensoryFeedback(.success, trigger: counted)
        .sensoryFeedback(.impact(weight: .medium), trigger: step == 2)
        .task {
            // Baobao stands with yesterday's count; leaps and spins, bursting into flame at the top; lands;
            // the count rolls and today stamps; the button comes up.
            if reduceMotion { step = 4; return }
            try? await Task.sleep(for: .seconds(0.7))
            #if DEBUG
            K.selfCheck()
            #endif
            let beats: [(Int, Double, Animation)] = [(1, 0, .linear(duration: 0)),
                                                     (2, FlameBaobao.apex, .spring(duration: 0.4, bounce: 0.5)),
                                                     (3, 0.75, .spring(duration: 0.45, bounce: 0.35)),
                                                     (4, 0.6, .easeOut(duration: 0.3))]
            for (s, wait, anim) in beats {
                try? await Task.sleep(for: .seconds(wait))
                withAnimation(anim) { step = s }
                if s == 3 { counted += 1; Sfx.play(.goal) }
            }
        }
    }
}

/// Baobao's streak moment, keyed like the Rive file in design/rive/streak (same frames at 60 fps): stands 0.7 s,
/// crouches, leaps and spins with its arms flung up, catches fire at the top (frame 75, `apex` after the leap starts:
/// a flash, the flame bursts, sunglasses drop on, embers fly, it warms to orange), drops, lands with a squash and
/// cheers; then burns on a loop with the flame licking, sparks rising and arms waving.
private struct FlameBaobao: View {
    let still: Bool
    /// When, after the leap starts, Baobao reaches the top and catches fire.
    static let apex = 0.55
    @State private var start = Date.now

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let p = Pose(frame: still ? 121 : tl.date.timeIntervalSince(start) * 60)
            ZStack {
                Ellipse().fill(.black.opacity(0.12))
                    .frame(width: 84, height: 11).scaleEffect(x: p.shadow, y: 1).opacity(p.shadowOpacity)
                    .position(x: 135, y: 443)
                stage(p)
                    .frame(width: 210, height: 230)
                    .rotationEffect(.radians(p.spin))
                    .scaleEffect(x: p.sx, y: p.sy, anchor: .bottom)
                    .position(x: 135, y: p.leap - 115)
            }
            .frame(width: 270, height: 480)
        }
        // The bottom 230 pt is where the flame rests; the space above is for the leap.
        .padding(.top, -250).frame(height: 230)
        .accessibilityHidden(true)
    }

    private func stage(_ p: Pose) -> some View {
        ZStack {
            Circle().fill(.white)
                .frame(width: 200, height: 200).scaleEffect(p.flash).opacity(p.flashOpacity)
                .position(x: 105, y: 115)
            ZStack {
                FlameShape().fill(Color(hex: 0xffe14a))
                    .frame(width: 210, height: 230)
                    .scaleEffect(x: p.outerX, y: p.outerY, anchor: .bottom).rotationEffect(.radians(p.outerTurn), anchor: .bottom)
                    .position(x: 105, y: 115)
                FlameShape().fill(Color(hex: 0xfff3a6))
                    .frame(width: 151.2, height: 165.6)
                    .scaleEffect(x: p.innerX, y: p.innerY, anchor: .bottom).rotationEffect(.radians(p.innerTurn), anchor: .bottom)
                    .position(x: 105, y: 230 - 6 - 82.8)
            }
            .scaleEffect(x: p.flameX, y: p.flameY, anchor: .bottom)
            .opacity(p.lit ? 1 : 0)
            BaobaoMark(mood: p.lit ? .cool : .happy, pose: p.baobao)
                .frame(width: 150, height: 150)
                .position(x: 105, y: 143)
            ZStack {
                ForEach(Array(Pose.embers.enumerated()), id: \.offset) { i, e in
                    Ellipse().fill(Color(hex: e.color)).frame(width: e.r * 2, height: e.r * 2.5)
                        .offset(x: e.x * p.burst, y: e.y * p.burst)
                }
            }
            .opacity(p.embers)
            .position(x: 105, y: 125)
            ForEach(0..<3, id: \.self) { i in
                Ellipse().fill(Color(hex: 0xfff3a6)).frame(width: Pose.sparkR[i] * 2, height: Pose.sparkR[i] * 2.6)
                    .opacity(p.sparks[i].opacity)
                    .position(x: 105 + Pose.sparkX[i], y: 230 + p.sparks[i].y)
            }
        }
    }
}

/// Where everything is at one moment of `FlameBaobao`: the Rive file's keys, evaluated at a frame (60 fps).
private struct Pose {
    var leap = 480.0, sx = 1.0, sy = 1.0, spin = 0.0, shadow = 1.0, shadowOpacity = 1.0
    var lit = false, flash = 0.3, flashOpacity = 0.0, flameX = 0.1, flameY = 0.1
    var outerX = 1.0, outerY = 1.0, outerTurn = 0.0, innerX = 1.0, innerY = 1.0, innerTurn = 0.0
    var baobao = BaobaoPose(), embers = 0.0, burst = 0.0
    var sparks = Array(repeating: (y: -150.0, opacity: 0.0), count: 3)

    static let embers: [(x: Double, y: Double, r: Double, color: UInt32)] = [
        (-112, -30, 7, 0xffe14a), (-78, -92, 5, 0xfff3a6), (-12, -120, 6, 0xffe14a),
        (58, -104, 4.5, 0xffffff), (108, -50, 6.5, 0xffd23a), (118, 20, 5, 0xfff3a6)]
    static let sparkX = [-40.0, 10, 50], sparkR = [4.0, 5, 3.5]
    /// Celebrate runs 122 frames; Burning then loops every 42.
    static let celebrate = 122.0, burning = 42.0

    init(frame f: Double) {
        let c = min(f, Self.celebrate - 1)
        sy = K.track(c, [(0, 1, io), (20, 1.03, io), (42, 1, .cubic(0.5, 0, 0.7, 1)), (51, 0.74, out), (58, 1.14, io), (75, 1, .linear),
                         (84, 1, fall), (99, 1.1, out), (104, 0.78, io), (112, 1.06, io), (121, 1, .linear)])
        sx = K.track(c, [(0, 1, io), (20, 0.985, io), (42, 1, .cubic(0.5, 0, 0.7, 1)), (51, 1.18, out), (58, 0.88, io), (75, 1, .linear),
                         (84, 1, fall), (99, 0.92, out), (104, 1.2, io), (112, 0.96, io), (121, 1, .linear)])
        leap = K.track(c, [(51, 480, .cubic(0.15, 0.7, 0.35, 1)), (75, 310, io), (84, 304, .cubic(0.55, 0, 0.95, 0.5)), (101, 480, .linear)])
        spin = K.track(c, [(51, 0, .cubic(0.45, 0, 0.25, 1)), (84, 2 * .pi, .linear)])
        shadow = K.track(c, [(51, 1.1, out), (75, 0.45, .linear), (84, 0.45, .cubic(0.55, 0, 0.95, 0.5)), (101, 1.15, .linear)])
        shadowOpacity = K.track(c, [(51, 1, .linear), (75, 0.4, .linear), (84, 0.4, .linear), (101, 1, .linear)])
        lit = c >= 75
        flashOpacity = lit ? K.track(c, [(75, 0.95, .cubic(0.2, 0.6, 0.4, 1)), (100, 0, .linear)]) : 0
        flash = K.track(c, [(75, 0.3, .cubic(0.1, 0.8, 0.3, 1)), (100, 1.7, .linear)])
        flameX = K.track(c, [(75, 0.1, .cubic(0.2, 0.9, 0.4, 1)), (83, 1.18, io), (92, 0.95, io), (100, 1, .linear)])
        flameY = K.track(c, [(75, 0.1, .cubic(0.2, 0.9, 0.4, 1)), (83, 1.22, io), (92, 0.94, io), (100, 1, .linear)])
        let arm = K.track(c, [(42, 0, io), (51, -0.35, out), (62, 1.5, io), (88, 1.1, io), (103, -0.2, out), (113, 0.7, io), (121, 0.3, .linear)])
        baobao = BaobaoPose(armL: arm, armR: arm,
                            top: K.track(c, [(44, 1, io), (53, 1.25, io), (61, 0.7, io), (72, 1.08, io), (80, 1, .linear),
                                             (102, 1, io), (107, 0.72, io), (114, 1.12, io), (121, 1, .linear)]),
                            glassesY: K.track(c, [(75, -45, .cubic(0.3, 1.5, 0.6, 1)), (87, 0, .linear)]),
                            warmth: K.track(c, [(75, 0, .linear), (86, 1, .linear)]))
        embers = lit ? K.track(c, [(75, 1, .linear), (98, 1, .linear), (118, 0, .linear)]) : 0
        burst = K.track(c, [(75, 0, .cubic(0, 0.6, 0.3, 1)), (112, 1, .linear)])

        guard f >= Self.celebrate else { return }
        let g = (f - Self.celebrate).truncatingRemainder(dividingBy: Self.burning)
        outerY = K.track(g, [(0, 1, io), (14, 1.07, io), (28, 0.96, io), (42, 1, .linear)])
        outerX = K.track(g, [(0, 1, io), (14, 0.96, io), (28, 1.03, io), (42, 1, .linear)])
        outerTurn = K.track(g, [(0, 0, io), (11, 0.05, io), (26, -0.04, io), (42, 0, .linear)])
        innerY = K.track(g, [(0, 1, io), (10, 0.92, io), (25, 1.08, io), (42, 1, .linear)])
        innerX = K.track(g, [(0, 1, io), (10, 1.05, io), (25, 0.95, io), (42, 1, .linear)])
        innerTurn = K.track(g, [(0, 0, io), (16, -0.06, io), (31, 0.05, io), (42, 0, .linear)])
        let wave = K.track(g, [(0, 0.3, io), (21, 0.65, io), (42, 0.3, .linear)])
        baobao.armL = wave; baobao.armR = wave
        sy = K.track(g, [(0, 1, io), (21, 1.03, io), (42, 1, .linear)])
        sparks = [
            (K.track(g, [(0, -140, rise), (30, -222, .linear)]), K.track(g, [(0, 0, .linear), (6, 1, .linear), (30, 0, .linear)])),
            (K.track(g, [(12, -150, rise), (41, -232, .linear)]), K.track(g, [(12, 0, .linear), (18, 1, .linear), (41, 0, .linear)])),
            (K.track(g, [(22, -130, rise), (42, -190, .linear)]), K.track(g, [(22, 0, .linear), (27, 1, .linear), (42, 0, .linear)]))]
    }

    private let io = K.Ease.cubic(0.42, 0, 0.58, 1), out = K.Ease.cubic(0.2, 0.8, 0.4, 1)
    private let fall = K.Ease.cubic(0.5, 0, 0.9, 0.6), rise = K.Ease.cubic(0.2, 0.5, 0.5, 1)
}

/// Keyframe tracks as Rive plays them: each key's ease shapes the segment that starts at it; before the first key and
/// after the last the value holds. Frames are 60 fps. Shared by the streak card and the splash.
enum K {
    enum Ease { case linear, cubic(Double, Double, Double, Double) }

    static func track(_ f: Double, _ keys: [(Double, Double, Ease)]) -> Double {
        guard let i = keys.lastIndex(where: { $0.0 <= f }) else { return keys[0].1 }
        guard i + 1 < keys.count else { return keys[i].1 }
        let (f0, v0, ease) = keys[i], (f1, v1, _) = keys[i + 1]
        return v0 + (v1 - v0) * eased((f - f0) / (f1 - f0), ease)
    }

    /// CSS-style cubic-bezier: solve x(s) = t for s, return y(s).
    static func eased(_ t: Double, _ ease: Ease) -> Double {
        guard case let .cubic(x1, y1, x2, y2) = ease else { return t }
        func bez(_ s: Double, _ a: Double, _ b: Double) -> Double { 3 * (1 - s) * (1 - s) * s * a + 3 * (1 - s) * s * s * b + s * s * s }
        var lo = 0.0, hi = 1.0, s = t
        for _ in 0..<24 { s = (lo + hi) / 2; if bez(s, x1, x2) < t { lo = s } else { hi = s } }
        return bez(s, y1, y2)
    }

    #if DEBUG
    static func selfCheck() {
        let ease = Ease.cubic(0.42, 0, 0.58, 1)
        assert(abs(eased(0.5, ease) - 0.5) < 1e-4 && eased(0, ease) < 1e-4 && abs(eased(1, ease) - 1) < 1e-4, "ease-in-out is symmetric")
        let keys: [(Double, Double, Ease)] = [(10, 2, .linear), (20, 4, .linear)]
        assert(track(0, keys) == 2 && track(15, keys) == 3 && track(30, keys) == 4, "tracks hold outside their keys")
    }
    #endif
}

/// A round-bottomed flame with three tongues licking up and to the right.
private struct FlameShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var path = Path()
        path.move(to: p(0.5, 1))
        path.addCurve(to: p(0.04, 0.6), control1: p(0.2, 1), control2: p(0.02, 0.84))
        path.addCurve(to: p(0.2, 0.26), control1: p(0.05, 0.45), control2: p(0.1, 0.34))
        path.addCurve(to: p(0.34, 0.3), control1: p(0.24, 0.32), control2: p(0.3, 0.33))
        path.addCurve(to: p(0.48, 0.04), control1: p(0.34, 0.18), control2: p(0.4, 0.1))
        path.addCurve(to: p(0.62, 0.22), control1: p(0.52, 0.12), control2: p(0.57, 0.2))
        path.addCurve(to: p(0.84, 0), control1: p(0.68, 0.12), control2: p(0.76, 0.04))
        path.addCurve(to: p(0.86, 0.36), control1: p(0.84, 0.12), control2: p(0.8, 0.24))
        path.addCurve(to: p(0.96, 0.6), control1: p(0.92, 0.42), control2: p(0.97, 0.5))
        path.addCurve(to: p(0.5, 1), control1: p(0.96, 0.86), control2: p(0.78, 1))
        path.closeSubpath()
        return path
    }
}

/// This week, Monday to Sunday: pale ticks for days studied, today's tick in white (stamping in when `tickToday`
/// turns on), days still to come in dark orange.
private struct WeekRow: View {
    let days: [StudyDay]
    let tickToday: Bool

    var body: some View {
        let cal = Calendar.current
        let week = cal.dateInterval(of: .weekOfYear, for: Date.now.studyNoon)!.start.addingTimeInterval(12 * 3600)
        let dates = (0..<7).map { cal.date(byAdding: .day, value: $0, to: week)! }
        let studied = Set(days.filter { $0.seconds >= 60 }.map(\.key))
        let today = Date.now.dayKey
        HStack(spacing: 0) {
            ForEach(dates, id: \.self) { d in
                let key = d.dayKey, isToday = key == today
                let ticked = isToday ? tickToday : studied.contains(key)
                VStack(spacing: 10) {
                    Text(String(d.formatted(.dateTime.weekday(.abbreviated)).prefix(2)))
                        .font(.display(15, .heavy)).foregroundStyle(Color(hex: isToday ? 0xffffff : 0xffe3a3))
                    ZStack {
                        Circle().fill(Color(hex: 0xd97706).opacity(0.75))
                        if ticked {
                            Circle().fill(isToday ? Color.white : Color(hex: 0xffd46b))
                                .transition(.scale(scale: 0.3).combined(with: .opacity))
                            Image(systemName: "checkmark").font(.system(size: 16, weight: .black)).foregroundStyle(Color(hex: 0xf59e0b))
                                .transition(.scale(scale: 0.1))
                        }
                    }
                    .frame(width: 38, height: 38)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .accessibilityHidden(true)
    }
}
