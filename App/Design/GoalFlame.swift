import SwiftUI

/// The fire of the daily goal's card: a spark at the bottom swells into a flame, throws embers out as it catches, then burns on,
/// its tongues licking up. Drawn in a 200×170 box. The web's GoalFlame draws the same numbers.
struct GoalFlame: View {
    @State private var start = Date.now
    @Environment(\.accessibilityReduceMotion) private var reduce

    var body: some View {
        TimelineView(.animation(paused: reduce)) { time in
            let t = reduce ? 3 : max(0, time.date.timeIntervalSince(start))
            Canvas { c, _ in Self.draw(c, t) }
        }
        .frame(width: 200, height: 170)
        .accessibilityHidden(true)
    }

    private static func draw(_ c: GraphicsContext, _ t: Double) {
        // A spring let go at 0.15 s: past its height, back, and still.
        let s = max(0, t - 0.15), up = 1 - exp(-6 * s) * cos(8 * s), wide = 1 - exp(-6.5 * s) * cos(7 * s)
        let glow = min(1, s * 2) * (0.9 + 0.1 * sin(t * 5))
        c.fill(Path(ellipseIn: CGRect(x: 15, y: 10, width: 170, height: 160)),
               with: .radialGradient(Gradient(colors: [Color(hex: 0xffc24d).opacity(0.4 * glow), Color(hex: 0xffc24d).opacity(0)]), center: CGPoint(x: 100, y: 95), startRadius: 8, endRadius: 80))
        // Embers, behind the fire: a ring of them as it catches, then one after another off the top.
        func ember(_ x: Double, _ y: Double, _ r: Double, _ hex: UInt32, _ o: Double) {
            guard r > 0, o > 0 else { return }
            c.fill(Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2)), with: .color(Color(hex: hex).opacity(o)))
        }
        let b = (t - 0.3) / 0.9
        if b > 0, b < 1 {
            for i in 0..<12 {
                let a = (Double(i) + 0.5) / 12 * 2 * .pi, far = (62 + Double(i * 7 % 5) * 6) * (1 - pow(1 - b, 3))
                ember(100 + cos(a) * far, 100 + sin(a) * far * 0.85 + 14 * b * b, (i % 2 == 0 ? 4.5 : 3) * (1 - b), i % 3 == 0 ? 0xffdc3d : 0xff9600, 1)
            }
        }
        for i in 0..<7 {
            let n = Double(i), age = (t - 0.8) / (1.5 + n.truncatingRemainder(dividingBy: 3) * 0.3) - n / 7
            guard age > 0 else { continue }
            let p = age.truncatingRemainder(dividingBy: 1)
            ember(100 + (n - 3) * 11 + 7 * sin(p * 6 + n * 2), 96 - 88 * p, (2.4 + Double(i % 3)) * (1 - p), i % 2 == 0 ? 0xffb800 : 0xff8a00, min(1, p * 6))
        }
        var fire = c
        fire.translateBy(x: 100, y: 160); fire.scaleBy(x: max(0.01, wide), y: max(0.01, up))
        fire.scaleBy(x: 2.9, y: 2.9); fire.translateBy(x: -24, y: -48)
        Flame.paint(fire, t / Flame.seconds, Flame.lit)
    }
}
