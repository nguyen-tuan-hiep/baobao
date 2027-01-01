import SwiftUI

/// The one flame, in the icons' 48-point box: plump, with three round-ended tongues, each reaching and swaying in its own time.
/// `t` counts loops (a whole number later it is back where it was); nil is the flame at rest. The web's lib/flame.ts is the same.
enum Flame {
    static let seconds = 1.8
    /// The line round the body that rounds its tongues.
    static let edge = 4.0

    static func body(_ t: Double?) -> Path {
        let main = (x: 1.3 * wave(t, 2, 0) + 0.5 * wave(t, 3, 1), y: 1.6 * wave(t, 2, 0.6) + 0.6 * wave(t, 1, 2))
        let left = (x: 0.9 * wave(t, 2, 1.9), y: 1.9 * wave(t, 2, 2.4) + 0.6 * wave(t, 3, 0))
        let right = (x: 0.9 * wave(t, 2, 4.1), y: 1.9 * wave(t, 2, 4.4) + 0.6 * wave(t, 3, 2))
        return path([at(24, 44),
                     at(14.5, 44), at(7.5, 38.6), at(7.5, 30),
                     at(7.5, 25, left, 0.3), at(9.6, 22.6, left, 0.6), at(10.4, 17, left, 1),
                     at(13, 18.4, left, 0.6), at(14.4, 21.6, left, 0.3), at(16.4, 20.6, left, 0.1),
                     at(20, 18.6, main, 0.1), at(18.6, 10.6, main, 0.6), at(23.4, 4.4, main, 1),
                     at(26, 9.4, main, 0.6), at(30.4, 12.6, main, 0.3), at(32, 17.6, right, 0.1),
                     at(32.7, 19.8, right, 0.3), at(34.6, 17.4, right, 0.6), at(35.4, 13.4, right, 1),
                     at(38.4, 18.6, right, 0.6), at(40.5, 24, right, 0.3), at(40.5, 30),
                     at(40.5, 38.6), at(33.5, 44), at(24, 44)])
    }

    /// The drop inside.
    private static func core(_ t: Double?) -> Path {
        let tip = (x: 0.9 * wave(t, 2, -0.7), y: 1.5 * wave(t, 2, 0) + 0.5 * wave(t, 3, 1))
        return path([at(24, 42), at(17, 42), at(12.6, 38.4), at(12.6, 33), at(12.6, 27.4, tip, 0.2), at(19.4, 26, tip, 0.5), at(22.6, 19.4, tip, 1),
                     at(25.6, 25, tip, 0.5), at(35.4, 26.6, tip, 0.2), at(35.4, 33), at(35.4, 38.4), at(31, 42), at(24, 42)])
    }

    /// Flat colours over a darker lower edge, like the other icons: the edge, the body, the drop and its heart.
    static func paint(_ c: GraphicsContext, _ t: Double?, _ colors: [UInt32]) {
        let body = body(t), core = core(t.map { $0 - 0.08 })
        func layer(_ p: Path, _ hex: UInt32, _ width: Double, _ move: CGAffineTransform = .identity) {
            var c = c; c.concatenate(move)
            fill(c, p, hex, width)
        }
        func inside(_ k: Double) -> CGAffineTransform { CGAffineTransform(translationX: 24, y: 42.5).scaledBy(x: k, y: k).translatedBy(x: -24, y: -42) }
        layer(body, colors[0], edge, CGAffineTransform(translationX: 0, y: 2)); layer(body, colors[1], edge)
        layer(core, colors[2], 3, inside(0.86)); layer(core, colors[3], 3, inside(0.5))
    }

    static let lit: [UInt32] = [0xe86a00, 0xff9600, 0xffc62b, 0xfff0a8]

    /// A shape and the line that rounds it.
    static func fill(_ c: GraphicsContext, _ p: Path, _ hex: UInt32, _ width: Double) {
        let color = GraphicsContext.Shading.color(Color(hex: hex))
        c.fill(p, with: color); c.stroke(p, with: color, style: StrokeStyle(lineWidth: width, lineJoin: .round))
    }

    private static func wave(_ t: Double?, _ times: Double, _ phase: Double) -> Double { t.map { sin(2 * .pi * times * $0 + phase) } ?? 0 }
    /// A point that goes along with a tip by `k`.
    private static func at(_ x: Double, _ y: Double, _ tip: (x: Double, y: Double) = (0, 0), _ k: Double = 0) -> CGPoint { CGPoint(x: x + tip.x * k, y: y + tip.y * k) }
    /// A start, then curves of three points each.
    private static func path(_ p: [CGPoint]) -> Path {
        var out = Path(); out.move(to: p[0])
        for i in stride(from: 1, to: p.count, by: 3) { out.addCurve(to: p[i + 2], control1: p[i], control2: p[i + 1]) }
        out.closeSubpath()
        return out
    }
}
