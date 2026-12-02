import SwiftUI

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
