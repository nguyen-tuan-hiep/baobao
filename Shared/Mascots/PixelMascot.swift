import SwiftUI

/// The pixel-art mascots, picked in Settings › Appearance instead of Baobao. Drawn in the same 200-point box, on a 10-point grid. They share
/// one build (a block of a body, arms at the sides, stubby legs, the eyes in one place), so every scene's costumes fit them all.
enum PixelMascot {
    enum Eyes { case open(dx: CGFloat = 0, dy: CGFloat = 0), closed, happy, wink, star, cool, sad }

    private static let dark = Color(hex: 0x1f1410), cheek = Color(hex: 0xf2a08a)

    static func limb(_ look: Mascot) -> Color { Color(hex: look == .gungun ? 0x57504d : look == .longlong ? 0x329a6b : look == .jiujiu ? 0x7a5bd6 : 0x4796dd) }
    /// How high the body bobs at `w`.
    static func lift(_ w: Double) -> CGFloat { 3 * abs(w) }

    /// An arm that reaches from the shoulder to where the hand is.
    static func arm(_ ctx: GraphicsContext, _ look: Mascot, from: CGPoint, to hand: CGPoint) {
        for i in 0...8 {
            let k = CGFloat(i) / 8
            ctx.fill(Path(CGRect(x: from.x + (hand.x - from.x) * k - 8, y: from.y + (hand.y - from.y) * k - 8, width: 16, height: 16)), with: .color(limb(look)))
        }
    }

    /// `waving` holds the right arm up; `w` (-1 to 1) is where the loop is: the body bobs on its legs.
    /// For a scene: `rise` and `lean` move the body, in pixels, over its planted feet (below 0 it crouches), `kick`
    /// throws the last leg out behind, and `hand` is where the left hand is in the box, on an arm that reaches it.
    /// Without one of its `arms`, that one is drawn on its own, by `arm`. The opening draws the fox without its `tails`, and those on their own.
    static func draw(_ ctx: GraphicsContext, look: Mascot = .current, eyes: Eyes = .open(), waving: Bool = false, w: Double = 0,
                     rise: CGFloat = 0, lean: CGFloat = 0, kick: Bool = false, hand: CGPoint? = nil, arms: (left: Bool, right: Bool) = (true, true), tails: Bool = true) {
        let lift = lift(w) + rise * 10, panda = look == .gungun, dragon = look == .longlong, fox = look == .jiujiu
        let body = Color(hex: panda ? 0xf7f1e4 : dragon ? 0x43b581 : fox ? 0x9a7bf0 : 0x74bdf5), limb = limb(look), eye = panda ? .white : dark
        /// A block of the body, which moves; the feet are drawn on their own.
        func px(_ x: CGFloat, _ y: CGFloat, _ wd: CGFloat = 1, _ h: CGFloat = 1, _ c: Color, lift: CGFloat) {
            ctx.fill(Path(CGRect(x: 20 + (x + lean) * 10, y: 60 + y * 10 - lift, width: wd * 10 + 0.5, height: h * 10 + 0.5)), with: .color(c))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: 44, y: 160, width: 112, height: 14)), with: .color(.black.opacity(0.1)))
        let sock = Color(hex: 0x4a3596)
        if fox && tails {
            for i in tailOrder {
                // They breathe in and out by turns.
                let a = tailAngle(i), out = (i % 2 == 0 ? 2 : -2) * w
                var t = ctx
                t.translateBy(x: lean * 10 + sin(a) * out, y: -lift - cos(a) * out)
                tail(t, i)
            }
        }
        // Legs run from the body down to the ground, however high it is, so they never come apart from it.
        let legs: [CGFloat] = [3, 10]
        for x in legs.prefix(kick ? legs.count / 2 : legs.count) {
            ctx.fill(Path(CGRect(x: 20 + x * 10, y: 135 - lift, width: 30.5, height: 25 + lift)), with: .color(limb))
            // An elephant's toenails.
            if look == .xiangxiang { for i in 0..<3 { ctx.fill(Path(CGRect(x: 21.5 + x * 10 + CGFloat(i) * 10, y: 154, width: 7, height: 6)), with: .color(Color(hex: 0xe6f4ff))) } }
            if fox { ctx.fill(Path(CGRect(x: 20 + x * 10, y: 152, width: 30.5, height: 8)), with: .color(sock)) }
        }
        if kick { px(13, 6.5, 2, 1.2, limb, lift: lift); px(14.5, 7.2, 1.5, 1.2, limb, lift: lift) }
        if panda {
            // Round ears, a rounder block, dark across the shoulders, and the patches its eyes sit in.
            for x in [2.0, 11] { px(x + 0.5, -0.8, 2, 1, limb, lift: lift); px(x, 0, 3, 1.8, limb, lift: lift) }
            px(3, 0.6, 10, 7.4, body, lift: lift); px(2, 1.4, 12, 5.9, body, lift: lift)
            px(2, 6, 12, 1.1, limb, lift: lift)
            px(13, 2, 1, 4, Color(hex: 0xe4d9c4), lift: lift)
            if case .cool = eyes {} else {
                for (x, out) in [(4.5, 4.0), (9.5, 10)] { px(x, 2.4, 2, 2.1, limb, lift: lift); px(out, 3, 2, 2, limb, lift: lift) }
            }
            px(7.4, 4.4, 1.2, 0.6, dark, lift: lift)
        } else if dragon {
            // Gold horns, a flame of a crest and tail, a pale muzzle with whiskers, and a cream belly.
            let gold = Color(hex: 0xffc83d), flame = Color(hex: 0xf0742e)
            for (x, tip) in [(3.4, 2.5), (11.6, 12.5)] { px(x, -1.2, 1, 2.4, gold, lift: lift); px(tip, -1.8, 1, 1.2, gold, lift: lift) }
            px(6.5, 0.2, 3, 1, flame, lift: lift); px(7.2, -0.8, 1.6, 1.2, flame, lift: lift)
            px(13.5, 6.5, 2.4, 1, limb, lift: lift); px(15.6, 6.2, 1.2, 1.2, flame, lift: lift)
            px(2, 1, 12, 7, body, lift: lift)
            px(5, 7, 6, 1, Color(hex: 0xf6e3b8), lift: lift)
            px(5.8, 5, 4.4, 1.6, Color(hex: 0x9be0bb), lift: lift)
            for x in [6.7, 8.8] { px(x, 5.4, 0.5, 0.5, dark, lift: lift) }
            for x in [3.6, 10.2] { px(x, 6.2, 2.2, 0.35, gold, lift: lift) }
        } else if fox {
            // Pointed ears, a cream mask, a gold moon on its forehead, and a red cord with a bell.
            let cream = Color(hex: 0xfff3e2), gold = Color(hex: 0xffc83d), pink = Color(hex: 0xff9ec4)
            /// A block and its mirror image.
            func pair(_ x: CGFloat, _ y: CGFloat, _ wd: CGFloat, _ h: CGFloat, _ c: Color) { px(x, y, wd, h, c, lift: lift); px(16 - x - wd, y, wd, h, c, lift: lift) }
            pair(2.5, -0.5, 3, 1.5, body); pair(2.5, -1.5, 2.5, 1, body); pair(2.5, -2.5, 1.5, 1, body)
            pair(2.5, -3.5, 0.5, 1, sock); pair(3, -3, 0.5, 0.5, sock)
            pair(3, -0.5, 1.5, 1.5, pink); pair(3, -1.5, 1, 1, pink)
            px(2.5, 0.5, 11, 0.5, body, lift: lift); px(2, 1, 12, 7, body, lift: lift)
            px(6, 1, 4, 0.5, Color(hex: 0xb9a1ff), lift: lift)
            px(13.5, 1, 0.5, 6.5, limb, lift: lift); px(2, 7.5, 12, 0.5, limb, lift: lift)
            pair(1.5, 5.5, 0.5, 1, cream); pair(2, 5, 2, 2, cream); pair(4, 5.5, 1, 1.5, cream); pair(5, 6, 3, 1, cream); pair(7, 5, 1, 1, cream)
            if case .sad = eyes {} else { pair(4.5, 1.9, 1.5, 0.4, cream) }
            px(7.5, 4.9, 1, 0.6, dark, lift: lift); px(7.8, 5.5, 0.4, 0.4, dark, lift: lift)
            for (x, y, wd, h) in [(0.35, 0, 0.7, 1.75), (0, 0.35, 0.35, 1.05)] as [(CGFloat, CGFloat, CGFloat, CGFloat)] { px(7.4 + x, 1.3 + y, wd, h, gold, lift: lift) }
            px(7.75, 2, 0.7, 0.35, body, lift: lift); px(8.1, 1.65, 0.35, 1.05, body, lift: lift)
            px(3, 7, 10, 0.6, Color(hex: 0xe0454f), lift: lift)
            px(7.3, 7, 1.4, 1.3, gold, lift: lift); px(7.3, 7, 1.4, 0.3, Color(hex: 0xffe08a), lift: lift); px(7.8, 7.8, 0.4, 0.5, Color(hex: 0x8a5a12), lift: lift)
        } else {
            // Big ears, pink inside, a tuft of hair, a red and gold cloth on its forehead, and a trunk that curls up at the end.
            let pink = Color(hex: 0xffb3c9), red = Color(hex: 0xe0454f), gold = Color(hex: 0xffc83d), light = Color(hex: 0x9ad3fb)
            for (x, y, wd, h, c) in [(-0.4, 1.4, 2.4, 3.8, body), (-1, 2, 0.6, 2.6, body), (-0.4, 4.8, 2.4, 0.4, limb), (-1, 4.2, 0.6, 0.4, limb), (0.1, 2, 1.5, 2.4, pink), (-0.4, 2.5, 0.5, 1.5, pink), (1.7, 1.4, 0.3, 3.8, limb)] as [(CGFloat, CGFloat, CGFloat, CGFloat, Color)] {
                px(x, y, wd, h, c, lift: lift); px(16 - x - wd, y, wd, h, c, lift: lift)
            }
            px(7, -0.7, 0.6, 1.1, limb, lift: lift); px(8.3, -0.4, 0.6, 0.8, limb, lift: lift)
            px(3, 0.3, 10, 0.8, body, lift: lift); px(2, 1, 12, 7, body, lift: lift)
            px(3, 0.3, 2, 0.4, light, lift: lift)
            px(13.5, 1.2, 0.5, 6.3, limb, lift: lift); px(2, 7.5, 12, 0.5, limb, lift: lift)
            px(5.5, 0.3, 5, 0.9, red, lift: lift); px(6.3, 1.2, 3.4, 0.6, red, lift: lift); px(7.1, 1.8, 1.8, 0.5, red, lift: lift)
            px(5.5, 1.2, 0.8, 0.3, gold, lift: lift); px(9.7, 1.2, 0.8, 0.3, gold, lift: lift); px(6.3, 1.8, 0.8, 0.3, gold, lift: lift); px(8.9, 1.8, 0.8, 0.3, gold, lift: lift); px(7.4, 2.3, 1.2, 0.4, gold, lift: lift)
            px(7.5, 0.7, 1, 0.9, gold, lift: lift)
            px(7, 4, 2, 3.8, light, lift: lift); px(8.6, 4, 0.4, 3.4, limb, lift: lift)
            px(7, 7.2, 3.6, 1.2, light, lift: lift); px(7, 8.2, 3.6, 0.3, limb, lift: lift); px(9.8, 6.4, 1, 1.9, light, lift: lift); px(9.8, 6.4, 1, 0.35, pink, lift: lift)
            for y in [4.9, 5.7, 6.5] { px(7, y, 1.6, 0.25, limb, lift: lift) }
        }
        // Arms: stubs at the sides, one reaching for `hand`, or one held up and out, as thick as it is at rest.
        if let hand {
            arm(ctx, look, from: CGPoint(x: 38 + lean * 10, y: 108 - lift), to: hand)
        } else if arms.left { px(0, panda ? 5 : 4, 2, 2, limb, lift: lift); if fox { px(0, 5.4, 2, 0.6, sock, lift: lift) } }
        if waving { px(14, 2.8, 1.5, 1.8, limb, lift: lift); px(14.7, 1.4, 1.6, 2, limb, lift: lift) } else if arms.right { px(14, panda ? 5 : 4, 2, 2, limb, lift: lift) }
        if fox { if waving { px(14.7, 1.4, 1.6, 0.6, sock, lift: lift) } else if arms.right { px(14, 5.4, 2, 0.6, sock, lift: lift) } }
        let blush = fox ? Color(hex: 0xff9db0) : cheek
        px(panda ? 3 : 4, 5, 1, 1, blush, lift: lift); px(panda ? 12 : 11, 5, 1, 1, blush, lift: lift)
        // In a panda's patch the eye is light, and smaller.
        func iris(_ x: CGFloat, _ y: CGFloat = 3) {
            px(x, y + (panda ? 0.2 : 0), 1, panda ? 1.2 : 2, eye, lift: lift)
            if fox { px(x, y + 0.1, 0.45, 0.6, .white, lift: lift) }
        }
        /// A little ^.
        func arch(_ x: CGFloat) { px(x - 0.5, 4, 0.5, 0.5, eye, lift: lift); px(x, 3.5, 1, 0.5, eye, lift: lift); px(x + 1, 4, 0.5, 0.5, eye, lift: lift) }
        switch eyes {
        case .open(let dx, let dy):
            for x in [5.0, 10] { iris(x + dx / 10, 3 + dy / 10) }
        case .closed:
            for x in [5.0, 10] { px(x, panda ? 3.7 : 4.4, 1, 0.4, eye, lift: lift) }
        case .wink: iris(5); arch(10)
        case .happy: arch(5); arch(10)
        case .star:
            for x in [5.0, 10] { px(x, 3, 1, 2, Color(hex: 0xffd24a), lift: lift); px(x - 0.5, 3.5, 2, 1, Color(hex: 0xffd24a), lift: lift) }
        case .cool:
            px(3, 3, 10, 0.5, dark, lift: lift); px(4, 3, 3, 1.5, dark, lift: lift); px(9, 3, 3, 1.5, dark, lift: lift)
            px(4.5, 3.3, 0.5, 0.5, .white, lift: lift); px(9.5, 3.3, 0.5, 0.5, .white, lift: lift)
        case .sad:
            for x in [5.0, 10] { px(x, 3.5, 1, panda ? 1 : 1.5, eye, lift: lift) }
            px(4, 2.5, 1, 0.5, dark, lift: lift); px(11, 2.5, 1, 0.5, dark, lift: lift)
            px(5.2, 5.2, 0.6, 1, Color(hex: 0x7cc4ff), lift: lift)
        }
    }

    // MARK: The fox's tails

    /// The outer ones first, so each lies over the one beside it and the middle one is on top.
    static let tailOrder = [0, 8, 1, 7, 2, 6, 3, 5, 4]
    /// Which way tail `i` of nine points, from straight up, in radians. Set so that the ears hide none.
    static func tailAngle(_ i: Int) -> Double { [0, 18, 46, 67, 88][abs(i - 4)] * (i < 4 ? -1 : 1) * .pi / 180 }

    /// One tail, in the mascot's box.
    static func tail(_ ctx: GraphicsContext, _ i: Int) {
        for (color, path) in tailArt[i] { ctx.fill(path, with: .color(color)) }
    }

    /// Each tail as its blocks of each colour, worked out once: a curve off the back, fattest near its end, on a 5-point grid.
    private static let tailArt: [[(Color, Path)]] = (0..<9).map { i in
        let k = Double(i - 4) / 4, a = tailAngle(i), long = [96.0, 94, 98, 91, 88][abs(i - 4)]
        let from = (x: 100 + k * 26, y: 126.0), to = (x: 100 + sin(a) * long, y: 111 - cos(a) * long)
        let bend = (x: (from.x + to.x) / 2 - k * 20, y: (from.y + to.y) / 2 - 10 * abs(k))
        let spine = (0...40).map { n in
            let t = Double(n) / 40, u = 1 - t
            let r = t < 0.72 ? 5 + 9.5 * pow(sin(.pi * t / 0.72 / 2), 2) : 14.5 * max(0, 1 - pow((t - 0.72) / 0.34, 2)).squareRoot()
            return (x: u * u * from.x + 2 * t * u * bend.x + t * t * to.x, y: u * u * from.y + 2 * t * u * bend.y + t * t * to.y, t: t, r: max(2, r))
        }
        var paths: [UInt32: Path] = [:]
        for gx in 0..<40 {
            for gy in 0..<34 {
                let x = Double(gx) * 5 + 2.5, y = Double(gy) * 5 + 2.5
                let near = spine.map { (d: hypot(x - $0.x, y - $0.y) / $0.r, t: $0.t, x: $0.x) }.min { $0.d < $1.d }!
                guard near.d <= 1 else { continue }
                // Pink from behind the head up, so no scraps of purple show between the ears.
                let tip = near.t > 0.46
                let hex: UInt32 = near.d > 0.72 ? (tip ? 0xf48fbd : 0x5b40b0) : near.t > 0.84 ? 0xfff3e2 : tip ? 0xffc3dc : x < near.x - 2 ? 0x9a7bf0 : 0x8668e0
                paths[hex, default: Path()].addRect(CGRect(x: x - 2.5, y: y - 2.5, width: 5.3, height: 5.3))
            }
        }
        // The edge first: the blocks overlap by a hair, and it shouldn't be what shows.
        let edge: [UInt32] = [0x5b40b0, 0xf48fbd]
        return (edge + paths.keys.filter { !edge.contains($0) }).compactMap { hex in paths[hex].map { (Color(hex: hex), $0) } }
    }
}
