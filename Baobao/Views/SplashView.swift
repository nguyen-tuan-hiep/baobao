import SwiftUI

/// The opening: the launch screen's closed steamer (LaunchSteamer, a crop of frame 0) sits on the paper, its lid rattles twice with steam, then flies off as Baobao leaps
/// out with a spin, lands back in the steamer with a squash and cheers; the steamer drops away and Baobao flies up to
/// its spot in the top bar while the app fades in under it. About 1.8 s; tap to skip. Keyed at 60 fps with `K`, like
/// the streak card.
struct SplashView: View {
    let done: () -> Void
    /// Set once the app is active, i.e. on screen: the system keeps the launch screen up a while after the first
    /// frame, so a clock started earlier would play the motion behind it.
    @State private var start: Date?
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The last frame; reduce motion skips the leap and just fades Baobao sitting in the steamer.
    private static let end = 108.0, still = 80.0, stillFade = 0.45

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = Self.frozen ?? start.map { ctx.date.timeIntervalSince($0) } ?? 0
            GeometryReader { geo in
                scene(reduceMotion ? Self.still : t * 60, fade: reduceMotion ? min(1, max(0, (t - 0.15) / 0.3)) : nil, in: geo)
            }
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture { done() }
        .accessibilityHidden(true)
        .task(id: phase == .active) {
            guard phase == .active, start == nil else { return }
            start = .now
            if Self.frozen != nil { return }
            try? await Task.sleep(for: .seconds(reduceMotion ? Self.stillFade : Self.end / 60))
            done()
        }
    }

    private func scene(_ f: Double, fade: Double?, in geo: GeometryProxy) -> some View {
        let c = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
        // Baobao's centre sitting in the steamer, and its spot in the top bar (44 pt, centred in the nav bar).
        let rest = CGPoint(x: c.x, y: c.y - 55), bar = CGPoint(x: c.x, y: geo.safeAreaInsets.top + 23)
        let io = K.Ease.cubic(0.42, 0, 0.58, 1), out = K.Ease.cubic(0.2, 0.8, 0.4, 1)
        let basketY = K.track(f, [(24, 1, io), (27, 0.9, out), (34, 1.04, io), (40, 1, .linear)])
        let lidY = K.track(f, [(12, 0, io), (16, -7, io), (19, 0, io), (22, -9, io), (26, 0, .cubic(0.1, 0.7, 0.3, 1)), (48, -260, .linear)])
        let lidX = K.track(f, [(26, 0, .cubic(0.3, 0, 0.6, 1)), (48, 140, .linear)])
        let lidTurn = K.track(f, [(12, 0, io), (16, -0.08, io), (19, 0, io), (22, 0.1, io), (26, 0, .cubic(0.2, 0.6, 0.4, 1)), (48, 1.3, .linear)])
        let lidOpacity = K.track(f, [(38, 1, .linear), (48, 0, .linear)])
        let leap = K.track(f, [(26, 87, .cubic(0.15, 0.7, 0.35, 1)), (44, -140, io), (50, -146, .cubic(0.55, 0, 0.95, 0.5)), (64, 0, .linear)])
        let sy = K.track(f, [(26, 1, out), (30, 1.18, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 1.08, out),
                             (66, 0.8, io), (73, 1.06, io), (80, 1, .linear)])
        let sx = K.track(f, [(26, 1, out), (30, 0.88, io), (44, 1, .linear), (50, 1, .cubic(0.5, 0, 0.9, 0.6)), (62, 0.94, out),
                             (66, 1.18, io), (73, 0.97, io), (80, 1, .linear)])
        let spin = K.track(f, [(30, 0, .cubic(0.45, 0, 0.25, 1)), (56, 2 * .pi, .linear)])
        let arm = K.track(f, [(26, 0, io), (34, 1.4, io), (54, 1, io), (64, -0.2, out), (72, 0.9, io), (80, 0.5, io), (86, 0.9, io), (92, 0.5, .linear)])
        let top = K.track(f, [(28, 1, io), (34, 1.25, io), (42, 0.8, io), (50, 1, .linear), (64, 1, io), (69, 0.72, io), (76, 1.12, io), (84, 1, .linear)])
        // Leaving: the steamer drops away, Baobao flies to the top bar, the paper fades off the app.
        let away = K.track(f, [(86, 0, .cubic(0.5, 0, 0.9, 0.5)), (100, 1, .linear)])
        let fly = K.track(f, [(86, 0, .cubic(0.5, 0, 0.2, 1)), (106, 1, .linear)])
        let paper = fade.map { 1 - $0 } ?? K.track(f, [(90, 1, .linear), (108, 0, .linear)])
        let bao = CGPoint(x: rest.x + (bar.x - rest.x) * fly, y: rest.y + leap + (bar.y - rest.y) * fly)
        let steamer = c.y - 6

        return ZStack {
            Ink.paper.opacity(paper)
            ForEach(Array(Self.puffs.enumerated()), id: \.offset) { _, p in
                let k = (f - p.at) / 30
                if k > 0 && k < 1 {
                    Circle().fill(.white)
                        .frame(width: p.size, height: p.size)
                        .scaleEffect(0.5 + 0.9 * k)
                        .opacity(0.95 * (k < 0.2 ? k / 0.2 : (1 - k) / 0.8))
                        .position(x: c.x + p.x, y: steamer - 70 * K.eased(k, .cubic(0, 0, 0.58, 1)))
                }
            }
            BaobaoMark(mood: .happy, pose: BaobaoPose(armL: arm, armR: arm, top: top))
                .frame(width: 150, height: 150)
                .rotationEffect(.radians(spin))
                .scaleEffect(x: sx, y: sy, anchor: .bottom)
                .scaleEffect(1 - (1 - 44.0 / 150) * fly)
                .position(bao)
            Steamer()
                .frame(width: 208, height: 92)
                .scaleEffect(x: 1, y: basketY, anchor: .bottom)
                .position(x: c.x, y: c.y + 40 + 60 * away)
                .opacity(1 - away)
            SteamerLid()
                .frame(width: 214, height: 50)
                .rotationEffect(.radians(lidTurn))
                .offset(x: lidX, y: lidY)
                .opacity(lidOpacity)
                .position(x: c.x, y: c.y - 27)
        }
        .compositingGroup()
        .opacity(fade.map { 1 - $0 } ?? 1)
        .sensoryFeedback(.impact(weight: .light), trigger: f >= 26)
        .sensoryFeedback(.impact(weight: .medium), trigger: f >= 64)
    }

    /// Steam puffs: the frame each starts, its x from the steamer's centre, and its size.
    private static let puffs: [(at: Double, x: Double, size: Double)] = [
        (10, -50, 22), (16, 45, 26), (20, -15, 20),
        (26, -70, 30), (26, 0, 38), (26, 70, 30), (30, -35, 24), (30, 35, 24),
        (64, -85, 20), (64, 85, 20)]

    /// Screenshot hook: `-splashAt 0.8` holds the motion at that second.
    #if DEBUG
    private static let frozen = UserDefaults.standard.object(forKey: "splashAt") == nil ? nil : Optional(UserDefaults.standard.double(forKey: "splashAt"))
    #else
    private static let frozen: Double? = nil
    #endif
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
