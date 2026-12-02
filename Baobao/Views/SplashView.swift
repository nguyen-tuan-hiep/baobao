import SwiftUI

/// The opening, kept as short as Threads': the launch screen (LaunchBaobao in Baobao-Info.plist) already shows Baobao
/// at this size and spot, so the first frame matches it exactly. Once the app is on screen Baobao smiles, dips, then
/// shrinks away while the page fades in under it: about 0.45 s, the app itself ready behind. Tap to skip.
struct SplashView: View {
    let done: () -> Void
    /// Set once the app is active, i.e. on screen: the system keeps the launch screen up a while after the first
    /// frame, so a clock started earlier would play the motion behind it.
    @State private var start: Date?
    @Environment(\.scenePhase) private var phase
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Matches LaunchBaobao (BaobaoMark rendered at 180 pt, centred).
    static let bun: CGFloat = 180

    /// Seconds on the clock.
    private enum Beat {
        static let dip = 0.00...0.12, shrink = 0.10...0.40, fade = 0.12...0.45
        static var end: Double { fade.upperBound }
    }

    var body: some View {
        TimelineView(.animation) { ctx in
            let t = Self.frozen ?? start.map { ctx.date.timeIntervalSince($0) } ?? 0
            scene(t)
        }
        .ignoresSafeArea()
        .contentShape(.rect)
        .onTapGesture { done() }
        .accessibilityHidden(true)
        .task(id: phase == .active) {
            guard phase == .active, start == nil else { return }
            start = .now
            if Self.frozen != nil { return }
            try? await Task.sleep(for: .seconds(Beat.end))
            done()
        }
    }

    private func scene(_ t: Double) -> some View {
        let fade = ease(progress(t, Beat.fade), .inOut)
        // Reduce motion: no squash or shrink, just the cross-fade.
        let sq = reduceMotion ? 0 : sin(.pi * progress(t, Beat.dip)) * 0.06
        let shrink = reduceMotion ? 0 : ease(progress(t, Beat.shrink), .in)
        return ZStack {
            Ink.paper.opacity(1 - fade)
            BaobaoMark(mood: t > 0 ? .happy : .idle)
                .frame(width: Self.bun, height: Self.bun)
                .scaleEffect(x: 1 + sq, y: 1 - sq, anchor: .bottom)
                .scaleEffect(1 - shrink)
                .opacity(1 - ease(progress(t, Beat.shrink.lowerBound + 0.12...Beat.shrink.upperBound), .in))
        }
        .opacity(reduceMotion ? 1 - fade : 1)
        .sensoryFeedback(.impact(weight: .light), trigger: t > 0)
    }

    /// Screenshot hook: `-splashAt 0.2` holds the motion at that second.
    #if DEBUG
    private static let frozen = UserDefaults.standard.object(forKey: "splashAt") == nil ? nil : Optional(UserDefaults.standard.double(forKey: "splashAt"))
    #else
    private static let frozen: Double? = nil
    #endif

    private enum Curve { case `in`, inOut }
    private func progress(_ t: Double, _ r: ClosedRange<Double>) -> Double { min(1, max(0, (t - r.lowerBound) / (r.upperBound - r.lowerBound))) }
    private func ease(_ x: Double, _ c: Curve) -> Double {
        switch c {
        case .in: x * x * x
        case .inOut: x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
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
