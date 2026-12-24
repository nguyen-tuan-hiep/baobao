import SwiftUI

/// The pixel-art mascots, picked in Settings › Appearance instead of Baobao. Drawn in the same 200-point box, on a 10-point grid. They share
/// one build (a block of a body, arms at the sides, stubby legs, the eyes in one place), so every scene's costumes fit them all.
enum PixelMascot {
    /// Fangfang (方方, "square") has a knot on its head and four legs; Gungun (滚滚, "roly-poly", what pandas are called in China) is a panda;
    /// Longlong (龙龙) is a little dragon.
    enum Look: String { case fangfang = "pixel", gungun, longlong }

    /// The one picked, or nil for Baobao.
    static var look: Look? { Look(rawValue: UserDefaults.standard.string(forKey: Settings.mascot) ?? "") }
    static var on: Bool { look != nil }
    /// The picked mascot's name, who it says it is in the chat, and its emoji there.
    static var name: String { name(look?.rawValue ?? "") }
    /// The name of the mascot stored as `mascot`: a view that reads the setting for this changes with it.
    static func name(_ mascot: String) -> String { switch Look(rawValue: mascot) { case nil: "Baobao"; case .fangfang: "Fangfang"; case .gungun: "Gungun"; case .longlong: "Longlong" } }
    static var persona: String {
        switch look {
        case nil: "Baobao, a cheerful little steamed bun"
        case .fangfang: "Fangfang (方方), a cheerful little square pixel critter"
        case .gungun: "Gungun (滚滚), a cheerful little pixel panda"
        case .longlong: "Longlong (龙龙), a cheerful little pixel dragon"
        }
    }
    static var emoji: String { switch look { case nil: "🥟"; case .fangfang: "🟧"; case .gungun: "🐼"; case .longlong: "🐲" } }

    enum Eyes { case open(dx: CGFloat = 0, dy: CGFloat = 0), closed, happy, wink, star, cool, sad }

    private static let dark = Color(hex: 0x1f1410), cheek = Color(hex: 0xf2a08a)

    /// `waving` holds the right arm up; `w` (-1 to 1) is where the loop is: the body bobs on its legs.
    /// For a scene: `rise` and `lean` move the body, in pixels, over its planted feet (below 0 it crouches), `kick`
    /// throws the last leg out behind, and `hand` is where the left hand is in the box, on an arm that reaches it.
    static func draw(_ ctx: GraphicsContext, look: Look = look ?? .fangfang, eyes: Eyes = .open(), waving: Bool = false, w: Double = 0,
                     rise: CGFloat = 0, lean: CGFloat = 0, kick: Bool = false, hand: CGPoint? = nil) {
        let lift = 3 * abs(w) + rise * 10, panda = look == .gungun, dragon = look == .longlong
        let body = Color(hex: panda ? 0xf7f1e4 : dragon ? 0x43b581 : 0xd97757), limb = panda ? Color(hex: 0x57504d) : dragon ? Color(hex: 0x329a6b) : body, eye = panda ? .white : dark
        /// A block of the body, which moves; the feet are drawn on their own.
        func px(_ x: CGFloat, _ y: CGFloat, _ wd: CGFloat = 1, _ h: CGFloat = 1, _ c: Color, lift: CGFloat) {
            ctx.fill(Path(CGRect(x: 20 + (x + lean) * 10, y: 60 + y * 10 - lift, width: wd * 10 + 0.5, height: h * 10 + 0.5)), with: .color(c))
        }
        ctx.fill(Path(ellipseIn: CGRect(x: 44, y: 160, width: 112, height: 14)), with: .color(.black.opacity(0.1)))
        // Legs run from the body down to the ground, however high it is, so they never come apart from it.
        let legs: [CGFloat] = look == .fangfang ? [3, 5, 10, 12] : [3, 10]
        for x in legs.prefix(kick ? legs.count / 2 : legs.count) {
            ctx.fill(Path(CGRect(x: 20 + x * 10, y: 135 - lift, width: look == .fangfang ? 10.5 : 30.5, height: 25 + lift)), with: .color(limb))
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
        } else {
            px(6, 0, 4, 1, body, lift: lift)
            px(2, 1, 12, 7, body, lift: lift)
        }
        // Arms: stubs at the sides, one reaching for `hand`, or one held up and out, as thick as it is at rest.
        if let hand {
            let from = CGPoint(x: 38 + lean * 10, y: 108 - lift)
            for i in 0...8 {
                let k = CGFloat(i) / 8
                ctx.fill(Path(CGRect(x: from.x + (hand.x - from.x) * k - 8, y: from.y + (hand.y - from.y) * k - 8, width: 16, height: 16)), with: .color(limb))
            }
        } else { px(0, panda ? 5 : 4, 2, 2, limb, lift: lift) }
        if waving { px(14, 2.8, 1.5, 1.8, limb, lift: lift); px(14.7, 1.4, 1.6, 2, limb, lift: lift) } else { px(14, panda ? 5 : 4, 2, 2, limb, lift: lift) }
        px(panda ? 3 : 4, 5, 1, 1, cheek, lift: lift); px(panda ? 12 : 11, 5, 1, 1, cheek, lift: lift)
        // In a panda's patch the eye is light, and smaller.
        func iris(_ x: CGFloat, _ y: CGFloat = 3) { px(x, y + (panda ? 0.2 : 0), 1, panda ? 1.2 : 2, eye, lift: lift) }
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
}
