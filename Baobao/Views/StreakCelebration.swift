import SwiftUI
import SwiftData

/// Shown once a day, when today's first minute lights the streak: a flame pops up and flickers, the count rolls
/// from yesterday's to today's, and this week's track runs up to today.
struct StreakCelebration: View {
    let close: () -> Void
    @Query private var days: [StudyDay]
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var lit: Date?

    private static let fire = LinearGradient(colors: [Color(hex: 0xffc94a), Color(hex: 0xff8a1f), Color(hex: 0xff5a1f)], startPoint: .top, endPoint: .bottom)

    var body: some View {
        let streak = Progress.streak(days)
        ZStack {
            // A dark, blurred night behind the flame.
            ZStack { Rectangle().fill(.ultraThinMaterial); Color.black.opacity(0.72) }
                .environment(\.colorScheme, .dark)
                .ignoresSafeArea()
                .opacity(step >= 1 ? 1 : 0)

            VStack(spacing: 0) {
                Spacer()
                Flame(start: lit ?? .now, still: reduceMotion || lit == nil)
                    .frame(width: 150, height: 180)
                    .opacity(step >= 2 ? 1 : 0)
                // Yesterday's count in cold grey, rolling to today's in fire once the flame lands.
                Text("\(step >= 3 ? streak : max(streak - 1, 0))")
                    .font(.display(96, .black))
                    .monospacedDigit()
                    .foregroundStyle(step >= 3 ? AnyShapeStyle(Self.fire) : AnyShapeStyle(Color(hex: 0x4a5866)))
                    .contentTransition(.numericText(countsDown: false))
                    .opacity(step >= 2 ? 1 : 0)
                    .padding(.top, 4)
                Spacer()
                // Card and button rise together, pushing the flame up.
                if step >= 4 {
                    VStack(spacing: 18) {
                        VStack(spacing: 18) {
                            Text(streak <= 1 ? "A streak is born! Keep it up every day to help it grow." : "\(streak) days in a row. Keep it up every day to help it grow.")
                                .font(.callout.weight(.semibold)).foregroundStyle(.white).multilineTextAlignment(.center)
                            WeekTrack(days: days, run: step >= 5)
                        }
                        .padding(22)
                        .background(.white.opacity(0.09), in: .rect(cornerRadius: 28, style: .continuous))

                        Button(action: close) {
                            Text("I'm committed").font(.callout.weight(.bold)).foregroundStyle(.white)
                                .frame(maxWidth: .infinity, minHeight: 54)
                                .background(LinearGradient(colors: [Color(hex: 0xffa53a), Color(hex: 0xff6a1f)], startPoint: .top, endPoint: .bottom), in: .capsule)
                        }
                        .buttonStyle(.press)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .padding(.horizontal, 24).padding(.bottom, 24)
        }
        .accessibilityElement(children: .contain)
        .accessibilityAddTraits(.isModal)
        .sensoryFeedback(.success, trigger: step == 3)
        .task {
            // Backdrop; the flame's intro (it catches, loops, lands: about 2.1 s); count; card; track.
            let beats: [(Int, Double, Animation)] = [(1, 0, .easeOut(duration: 0.25)), (2, 0.15, .easeOut(duration: 0.2)),
                                                     (3, 2.15, .spring(duration: 0.5, bounce: 0.3)), (4, 0.8, .spring(duration: 0.55, bounce: 0.2)),
                                                     (5, 0.35, .smooth(duration: 0.7))]
            for (s, wait, anim) in beats {
                try? await Task.sleep(for: .seconds(reduceMotion ? 0 : wait))
                if s == 2 { lit = .now }
                withAnimation(reduceMotion ? nil : anim) { step = s }
                if s == 3 { Sfx.play(.goal) }
            }
        }
    }
}

/// The flame's whole act, after Me+: it sits cold and grey, squashes as it catches, loops round once like a comet,
/// curls into a spinning ball, drops into a tall thin spike, squashes wide and wobbles to rest, then flickers
/// with sparks drifting up.
private struct Flame: View {
    let start: Date
    var still: Bool

    private struct Pose { var x = 0.0, y = 0.0, sx = 1.0, sy = 1.0, rot = 0.0, lit = 1.0, ground = 1.0, center = false }

    var body: some View {
        TimelineView(.animation(paused: still)) { tl in
            let e = still ? 9 : tl.date.timeIntervalSince(start)
            let p = Self.pose(e)
            // Once settled: breathes taller and thinner and sways at the tip.
            let calm = min(max((e - 2.4) / 0.4, 0), 1)
            let breathe = 1 + calm * (0.035 * sin(e * 7) + 0.02 * sin(e * 11.3))
            let sway = calm * (0.04 * sin(e * 3.1) + 0.02 * sin(e * 8.7))
            ZStack {
                // Its shadow, and the warm glow it casts once lit.
                Ellipse().fill(.black.opacity(0.4)).frame(width: 110, height: 20).blur(radius: 3).offset(y: 90).opacity(p.ground)
                Ellipse().fill(Color(hex: 0xff8a1f).opacity(0.35)).frame(width: 120, height: 22).blur(radius: 12).offset(y: 88).opacity(p.ground * p.lit)
                ForEach(0..<7, id: \.self) { i in
                    let d = e - 2.4 - Double(i) * 0.23
                    let ph = d < 0 ? 0 : d.truncatingRemainder(dividingBy: 1.6) / 1.6
                    Circle().fill(Color(hex: 0xffa53a))
                        .frame(width: 3 + Double(i % 3), height: 3 + Double(i % 3))
                        .offset(x: sin(Double(i) * 12.99) * 70 + sin(ph * 6 + Double(i)) * 8, y: -30 - ph * 160)
                        .opacity(d < 0 || still ? 0 : 1 - ph)
                }
                ZStack {
                    flame(lit: false).opacity(1 - p.lit)
                    flame(lit: true).opacity(p.lit)
                }
                .scaleEffect(x: p.sx * (2 - breathe), y: p.sy * breathe, anchor: p.center ? .center : .bottom)
                .rotationEffect(.radians(p.rot))
                .offset(x: p.x, y: p.y)
                .transformEffect(CGAffineTransform(a: 1, b: 0, c: -sway, d: 1, tx: sway * 180, ty: 0))
            }
        }
    }

    @ViewBuilder private func flame(lit: Bool) -> some View {
        ZStack {
            if lit {
                FlameShape()
                    .fill(LinearGradient(colors: [Color(hex: 0xffb347), Color(hex: 0xff7a1a), Color(hex: 0xff5a1f)], startPoint: .top, endPoint: .bottom))
                    // Soft 3D: light from the top left, a deeper red low on the right.
                    .overlay {
                        ZStack {
                            RadialGradient(colors: [.white.opacity(0.35), .clear], center: UnitPoint(x: 0.3, y: 0.3), startRadius: 0, endRadius: 90)
                            RadialGradient(colors: [Color(hex: 0xe8401a).opacity(0.5), .clear], center: UnitPoint(x: 0.85, y: 0.95), startRadius: 0, endRadius: 100)
                        }
                        .clipShape(FlameShape())
                    }
                    .shadow(color: Color(hex: 0xff7a1a).opacity(0.5), radius: 18)
                Ellipse()
                    .fill(RadialGradient(colors: [Color(hex: 0xfffaf0), Color(hex: 0xffe2b8), Color(hex: 0xffb978)], center: UnitPoint(x: 0.45, y: 0.35), startRadius: 0, endRadius: 46))
                    .frame(width: 66, height: 80).blur(radius: 1.5).offset(y: 32)
            } else {
                FlameShape().fill(Color(hex: 0x4a5866))
                Ellipse().fill(Color(hex: 0x2f3a46)).frame(width: 66, height: 80).offset(y: 32)
            }
        }
    }

    private static func pose(_ e: Double) -> Pose {
        var p = Pose()
        func k(_ a: Double, _ b: Double) -> Double { min(max((e - a) / (b - a), 0), 1) }
        func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
        switch e {
        case ..<0.85: // cold, breathing slowly
            p.lit = 0; p.sy = 1 + 0.03 * sin(e * 6); p.sx = 2 - p.sy
        case ..<1.05: // squashes flat as it catches
            let s = ease(k(0.85, 1.05)); p.sy = 1 - 0.65 * s; p.sx = 1 + 0.45 * s; p.lit = s
        case ..<1.5: // leaps off and loops round once, tip trailing like a comet
            let a = -Double.pi / 4 - ease(k(1.05, 1.5)) * 2.25 * .pi
            p.x = cos(a) * 115; p.y = sin(a) * 115
            p.rot = atan2(-sin(a), -cos(a))
            p.sx = 0.5; p.sy = 0.5; p.center = true; p.ground = 0
        case ..<1.72: // curls into a spinning ball above
            p.y = -115; p.sx = 0.3; p.sy = 0.3; p.rot = (e - 1.5) * 28; p.center = true; p.ground = 0
        case ..<1.85: // drops to the ground
            let s = k(1.72, 1.85); p.y = -178 * (1 - s * s); p.sx = 0.3; p.sy = 0.3; p.ground = s
        case ..<2.0: // shoots up into a tall thin spike
            p.sx = 0.3; p.sy = 0.3 + 0.85 * ease(k(1.85, 2.0))
        case ..<2.08: // squashes wide
            let s = ease(k(2.0, 2.08)); p.sx = 0.3 + 1.0 * s; p.sy = 1.15 - 0.37 * s
        default: // wobbles to rest
            let d = e - 2.08, w = exp(-d * 6) * cos(d * 18)
            p.sx = 1 + 0.3 * w; p.sy = 1 - 0.22 * w
        }
        return p
    }
}

private struct FlameShape: Shape {
    func path(in r: CGRect) -> Path {
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.minX + x * r.width, y: r.minY + y * r.height) }
        var path = Path()
        path.move(to: p(0.5, 1))
        path.addCurve(to: p(0.06, 0.6), control1: p(0.22, 1), control2: p(0.06, 0.84))
        path.addCurve(to: p(0.24, 0.24), control1: p(0.06, 0.44), control2: p(0.14, 0.32))
        // A small tongue on the left, as flames lick up.
        path.addCurve(to: p(0.36, 0.36), control1: p(0.28, 0.3), control2: p(0.32, 0.36))
        path.addCurve(to: p(0.62, 0), control1: p(0.4, 0.2), control2: p(0.52, 0.06))
        path.addCurve(to: p(0.94, 0.58), control1: p(0.68, 0.22), control2: p(0.94, 0.32))
        path.addCurve(to: p(0.5, 1), control1: p(0.94, 0.84), control2: p(0.78, 1))
        path.closeSubpath()
        return path
    }
}

/// This week on one track: the fill runs from Monday to today, where a small flame sits.
private struct WeekTrack: View {
    let days: [StudyDay]
    let run: Bool
    var body: some View {
        let cal = Calendar.current
        let week = cal.dateInterval(of: .weekOfYear, for: Date.now.studyNoon)!.start.addingTimeInterval(12 * 3600)
        let dates = (0..<7).map { cal.date(byAdding: .day, value: $0, to: week)! }
        let today = dates.firstIndex { $0.dayKey == Date.now.dayKey } ?? 0
        VStack(spacing: 8) {
            GeometryReader { g in
                let slot = g.size.width / 7
                let x = slot * (CGFloat(today) + 0.5)
                ZStack(alignment: .leading) {
                    Capsule().fill(.white.opacity(0.12))
                    Capsule().fill(LinearGradient(colors: [Color(hex: 0xffc94a), Color(hex: 0xff7a1a)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: run ? x + 14 : 28)
                    FlameShape()
                        .fill(LinearGradient(colors: [Color(hex: 0xffb347), Color(hex: 0xff5a1f)], startPoint: .top, endPoint: .bottom))
                        .overlay(Ellipse().fill(Color(hex: 0xfff3dc)).frame(width: 11, height: 13).offset(y: 6))
                        // A thick white outline, like a sticker, so it reads on top of the fill.
                        .background(FlameShape().stroke(.white, style: StrokeStyle(lineWidth: 6, lineJoin: .round)))
                        .frame(width: 28, height: 34)
                        .offset(x: (run ? x : 14) - 14, y: -5)
                        .scaleEffect(run ? 1 : 0.6)
                }
            }
            .frame(height: 28)
            HStack(spacing: 0) {
                ForEach(0..<7, id: \.self) { i in
                    Text(dates[i].formatted(.dateTime.weekday(.narrow)))
                        .font(.caption.weight(i == today ? .heavy : .semibold))
                        .foregroundStyle(i == today ? .white : .white.opacity(0.45))
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityHidden(true)
    }
}
