import SwiftUI

// MARK: - Baobao, the steamed-bun mascot (the web BrandMark art, 200×200 box)

enum Mood { case idle, happy, sad, thinking, starry }

struct BaobaoMark: View {
    var mood: Mood = .idle
    var live = false
    @State private var blink = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private static let bun = SVGPath.parse("M26 142C26 84 60 46 100 46C140 46 174 84 174 142C174 162 150 170 100 170C50 170 26 162 26 142Z")
    private static let knot = SVGPath.parse("M89 54C89 45 94 40 100 40C106 40 111 45 111 54C106 57 94 57 89 54Z")
    private static let pleats = ["M100 54C92 60 82 64 70 66", "M100 54C95 62 90 68 84 73", "M100 54V75",
                                 "M100 54C105 62 110 68 116 73", "M100 54C108 60 118 64 130 66"].map(SVGPath.parse)
    private static let highlight = SVGPath.parse("M38 128C40 98 56 70 84 56")
    private static let idleMouth = SVGPath.parse("M92 129Q96 134 100 129Q104 134 108 129")
    private static let happyEyes = SVGPath.parse("M70 121Q77 111 84 121M116 121Q123 111 130 121")
    private static let happyMouth = SVGPath.parse("M88 127H112Q110 144 100 144Q90 144 88 127Z")
    private static let sadBrows = SVGPath.parse("M67 106L85 100M115 100L133 106")
    private static let sadMouth = SVGPath.parse("M90 139Q100 129 110 139")
    private static let tear = SVGPath.parse("M86 124Q81 132 86 136Q91 132 86 124Z")
    private static let squint = SVGPath.parse("M70 119H86M114 119H130")
    private static let wavyMouth = SVGPath.parse("M91 133Q95.5 129 100 133Q104.5 137 109 133")
    private static let sweat = SVGPath.parse("M150 78Q144 88 150 92Q156 88 150 78Z")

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
        Canvas { ctx, size in
            let s = min(size.width, size.height) / 200
            ctx.translateBy(x: (size.width - 200 * s) / 2, y: (size.height - 200 * s) / 2)
            ctx.scaleBy(x: s, y: s)
            let ink = Palette.ink
            var shadow = ctx
            shadow.addFilter(.blur(radius: 3))
            shadow.fill(Path(ellipseIn: CGRect(x: 40, y: 165, width: 120, height: 18)), with: .color(.black.opacity(0.25)))
            ctx.fill(Self.bun, with: .linearGradient(Gradient(colors: [.white, Color(hex: 0xfbf3e8), Color(hex: 0xead6ba)]),
                                                     startPoint: CGPoint(x: 100, y: 46), endPoint: CGPoint(x: 100, y: 170)))
            ctx.stroke(Self.bun, with: .color(.white.opacity(0.8)), lineWidth: 3)
            ctx.stroke(Self.highlight, with: .color(.white), style: StrokeStyle(lineWidth: 4, lineCap: .round))
            for p in Self.pleats { ctx.stroke(p, with: .color(Color(hex: 0xd6ba92)), style: StrokeStyle(lineWidth: 4.5, lineCap: .round)) }
            ctx.fill(Self.knot, with: .linearGradient(Gradient(colors: [.white, Color(hex: 0xefe1cb)]), startPoint: CGPoint(x: 100, y: 40), endPoint: CGPoint(x: 100, y: 57)))
            for cx in [62.0, 138.0] { ctx.fill(Path(ellipseIn: CGRect(x: cx - 11, y: 128, width: 22, height: 12)), with: .color(Color(hex: 0xf58fae).opacity(0.55))) }
            switch mood {
            case .idle:
                for cx in [78.0, 122.0] {
                    let ry = blink ? 1.0 : 7.5
                    ctx.fill(Path(ellipseIn: CGRect(x: cx - 6.5, y: 118 - ry, width: 13, height: ry * 2)), with: .color(ink))
                    if !blink { ctx.fill(Path(ellipseIn: CGRect(x: cx + 0.3, y: 112.8, width: 4.4, height: 4.4)), with: .color(.white)) }
                }
                ctx.stroke(Self.idleMouth, with: .color(ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
            case .happy:
                ctx.stroke(Self.happyEyes, with: .color(ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                ctx.fill(Self.happyMouth, with: .color(ink))
            case .sad:
                for cx in [78.0, 122.0] { ctx.fill(Path(ellipseIn: CGRect(x: cx - 6, y: 115, width: 12, height: 12)), with: .color(ink)) }
                ctx.stroke(Self.sadBrows, with: .color(ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                ctx.stroke(Self.sadMouth, with: .color(ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                ctx.fill(Self.tear, with: .color(Color(hex: 0x7cc4ff)))
            case .thinking:
                ctx.stroke(Self.squint, with: .color(ink), style: StrokeStyle(lineWidth: 4.5, lineCap: .round))
                ctx.stroke(Self.wavyMouth, with: .color(ink), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
                ctx.fill(Self.sweat, with: .color(Color(hex: 0x7cc4ff)))
            case .starry:
                for cx in [78.0, 122.0] { ctx.fill(Self.star(at: CGPoint(x: cx, y: 117), r: 11), with: .color(Palette.streakCore)) ; ctx.stroke(Self.star(at: CGPoint(x: cx, y: 117), r: 11), with: .color(Palette.streak), lineWidth: 1.5) }
                ctx.fill(Self.happyMouth, with: .color(ink))
            }
        }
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
