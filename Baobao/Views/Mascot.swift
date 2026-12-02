import SwiftUI

// MARK: - Baobao, the steamed-bun mascot (flat style, matching images/baobao.png; 200×200 box)

enum Mood { case idle, happy, sad, thinking, starry }

struct BaobaoMark: View {
    var mood: Mood = .idle
    var live = false
    @State private var blink = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let bun = SVGPath.parse("M28 140C28 88 60 54 100 54C140 54 172 88 172 140C172 160 148 168 100 168C52 168 28 160 28 140Z")
    private static let mouth = SVGPath.parse("M87 126H113Q111 145 100 145Q89 145 87 126Z")
    private static let happyEyes = SVGPath.parse("M70 121Q77 111 84 121M116 121Q123 111 130 121")
    private static let sadBrows = SVGPath.parse("M67 106L85 100M115 100L133 106")
    private static let sadMouth = SVGPath.parse("M90 139Q100 129 110 139")
    private static let tear = SVGPath.parse("M86 124Q81 132 86 136Q91 132 86 124Z")
    private static let squint = SVGPath.parse("M70 119H86M114 119H130")
    private static let wavyMouth = SVGPath.parse("M91 133Q95.5 129 100 133Q104.5 137 109 133")
    private static let sweat = SVGPath.parse("M150 78Q144 88 150 92Q156 88 150 78Z")

    // Flat fills only: one cut shade, no gradients or glow.
    private static let dough = Color(hex: 0xfdedd6), doughShade = Color(hex: 0xf2d3a9), arm = Color(hex: 0xfbe1bf)
    private static let petal = Color(hex: 0xf0c68b), knot = Color(hex: 0xe2a961), cheek = Color(hex: 0xf8a3a6)
    private static let face = Color(hex: 0x3a2418), mouthFill = Color(hex: 0xb8473f), tongue = Color(hex: 0xf08a82), drop = Color(hex: 0x7cc4ff)

    /// A five-point star for the starry eyes.
    private static func star(at c: CGPoint, r: CGFloat) -> Path {
        Path { p in
            for i in 0..<10 {
                let a = Double(i) * .pi / 5 - .pi / 2, rr = i.isMultiple(of: 2) ? r : r * 0.45
                let pt = CGPoint(x: c.x + rr * cos(a), y: c.y + rr * sin(a))
                i == 0 ? p.move(to: pt) : p.addLine(to: pt)
            }
            p.closeSubpath()
        }
    }

    var body: some View {
        draw()
            .aspectRatio(1, contentMode: .fit)
            .accessibilityHidden(true)
            .task(id: live && !reduceMotion) {
                guard live && !reduceMotion else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(Double.random(in: 2.4...6)))
                    blink = true
                    try? await Task.sleep(for: .milliseconds(140))
                    blink = false
                }
            }
    }

    private func draw() -> some View {
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 200
            ctx.translateBy(x: (size.width - 200 * s) / 2, y: (size.height - 200 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            let ink = Self.face
            ctx.fill(Path(ellipseIn: CGRect(x: 44, y: 160, width: 112, height: 14)), with: .color(.black.opacity(0.1)))
            // The dough in its shade, then the lit dough shifted up-left: the shade is the crescent left on the right and bottom.
            var dough = ctx
            dough.clip(to: Self.bun)
            dough.fill(Self.bun, with: .color(Self.doughShade))
            dough.translateBy(x: -13, y: -8)
            dough.fill(Self.bun, with: .color(Self.dough))
            for side in [-1.0, 1.0] {
                var a = ctx
                a.translateBy(x: 100 + side * 68, y: 136)
                a.rotate(by: .degrees(side * 18))
                a.fill(Path(ellipseIn: CGRect(x: -12, y: -15, width: 24, height: 30)), with: .color(Self.arm))
            }
            // The pleated top: five rounded petals fanning out from the knot.
            let top = ctx
            for turn in [-76.0, -38, 0, 38, 76] {
                var p = top
                p.translateBy(x: 100, y: 58)
                p.rotate(by: .degrees(turn))
                p.fill(Path(roundedRect: CGRect(x: -7.5, y: 2, width: 15, height: 34), cornerRadius: 7.5), with: .color(Self.petal))
            }
            top.fill(Path(ellipseIn: CGRect(x: 88, y: 46, width: 24, height: 21)), with: .color(Self.knot))
            for cx in [64.0, 136.0] { ctx.fill(Path(ellipseIn: CGRect(x: cx - 11, y: 127, width: 22, height: 13)), with: .color(Self.cheek)) }
            func openMouth() {
                ctx.fill(Self.mouth, with: .color(Self.mouthFill))
                var t = ctx
                t.clip(to: Self.mouth)
                t.fill(Path(ellipseIn: CGRect(x: 91, y: 134, width: 18, height: 14)), with: .color(Self.tongue))
            }
            switch mood {
            case .idle:
                for cx in [78.0, 122.0] {
                    let ry = blink ? 1.0 : 7.5
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - 6, y: 117 - ry, width: 12, height: ry * 2)), with: .color(ink))
                }
                openMouth()
            case .happy:
                ctx.stroke(Self.happyEyes, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                openMouth()
            case .sad:
                for cx in [78.0, 122.0] { ctx.fill(Path(ellipseIn: CGRect(x: cx - 6, y: 115, width: 12, height: 12)), with: .color(ink)) }
                ctx.stroke(Self.sadBrows, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                ctx.stroke(Self.sadMouth, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                ctx.fill(Self.tear, with: .color(Self.drop))
            case .thinking:
                ctx.stroke(Self.squint, with: .color(ink), style: StrokeStyle(lineWidth: 5, lineCap: .round))
                ctx.stroke(Self.wavyMouth, with: .color(ink), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                ctx.fill(Self.sweat, with: .color(Self.drop))
            case .starry:
                for cx in [78.0, 122.0] { ctx.fill(Self.star(at: CGPoint(x: cx, y: 117), r: 11), with: .color(Palette.streak)) }
                openMouth()
            }
        }
    }
}


extension Rating {
    /// Baobao's face for each answer.
    var mood: Mood { switch self { case .again: .sad; case .hard: .thinking; case .good: .happy; case .easy: .starry } }
}

/// Baobao reacting to a rating, each with its own motion: a shiver for Again, a slow puzzled wobble for Hard,
/// a happy bounce for Good, and hops among spinning sparkles for Easy.
struct RatingReaction: View {
    let rating: Rating
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { ctx in
            let t = ctx.date.timeIntervalSinceReferenceDate
            let m = reduceMotion ? Motion() : motion(t)
            ZStack {
                if rating == .easy {
                    ForEach(0..<3) { i in
                        let a = t * 2.2 + Double(i) * 2.09
                        Image(systemName: "sparkle").font(.system(size: 14 + CGFloat(i) * 3, weight: .bold)).foregroundStyle(Palette.streakCore)
                            .offset(x: cos(a) * 52, y: sin(a) * 30 - 18)
                            .opacity(0.6 + 0.4 * sin(t * 6 + Double(i)))
                    }
                }
                BaobaoMark(mood: rating.mood)
                    .scaleEffect(x: 1 + m.squash, y: 1 - m.squash, anchor: .bottom)
                    .rotationEffect(.degrees(m.tilt), anchor: .bottom)
                    .offset(x: m.x, y: m.y)
            }
        }
        .accessibilityHidden(true)
    }

    private struct Motion { var x = 0.0, y = 0.0, tilt = 0.0, squash = 0.0 }

    private func motion(_ t: Double) -> Motion {
        switch rating {
        case .again: return Motion(x: sin(t * 38) * 2.5, tilt: -5)
        case .hard: return Motion(tilt: sin(t * 2.6) * 9, squash: 0.02 * sin(t * 5.2))
        case .good:
            let hop = abs(sin(t * 6))
            return Motion(y: -hop * 8, squash: (1 - hop) > 0.85 ? 0.06 : -0.02)
        case .easy:
            let hop = abs(sin(t * 7))
            return Motion(y: -hop * 16, tilt: sin(t * 7) * 7, squash: (1 - hop) > 0.85 ? 0.08 : -0.03)
        }
    }
}
